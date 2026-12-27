module Workouts.Composer exposing (Prepared, compose, find, prepare)

{-| Puts new workouts together from the blocks, for a filter.
-}

import Array exposing (Array)
import ById
import Dict
import Distinct
import Exercises.Exercise exposing (Exercise)
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter)
import Workouts.WithSubstitutes as WithSubstitutes exposing (Paired, Versions)
import Workouts.Workout as Workout exposing (Workout)


{-| What composing needs of the library whatever the filter is, so that another filter does not have to find it again.
-}
type Prepared
    = Prepared { index : WithSubstitutes.Index, blocks : List Candidate }


type Candidate
    = AsItIs Paired
    | WithVersions Block Versions


{-| Strength is about its exercise and its load, and a substitute would lose both.
-}
prepare : { library | exercises : List Exercise, blocks : List Block } -> Prepared
prepare library =
    let
        index : WithSubstitutes.Index
        index =
            WithSubstitutes.indexed library
    in
    Prepared
        { index = index
        , blocks =
            library.blocks
                |> List.map
                    (\block ->
                        if block.kind == Main Metcon then
                            WithVersions block (WithSubstitutes.versions index block)

                        else
                            AsItIs (WithSubstitutes.paired index block)
                    )
        }


{-| One workout for every main block that fits, unless it stays too short. The number, such as the day,
changes what comes with it, and which substitutes a metcon has. It only adds what still fits, so there is nothing
else to check in the end.
-}
compose : Int -> Filter -> Prepared -> List Workout
compose number filter (Prepared { index, blocks }) =
    let
        byPlace : List (Maybe Paired)
        byPlace =
            List.indexedMap (\place -> fittingVersion index filter (number + place)) blocks

        fitting : List Paired
        fitting =
            List.filterMap identity byPlace

        shelf : Shelf
        shelf =
            { byPlace = Array.fromList byPlace
            , warmUps = general WarmUp (List.map .block fitting)
            , coolDowns = general CoolDown (List.map .block fitting)
            }
    in
    fitting
        |> List.filter (\{ block } -> Block.isMain block && block.company == filter.company)
        |> List.indexedMap (\place main -> composeAround main (number + place) filter shelf)
        |> List.filterMap fromBlocks
        |> List.filter (Filter.fillsTime filter)
        |> Distinct.byId


{-| The blocks that fit, by their place in the library: there every main block finds what goes with it.
-}
type alias Shelf =
    { byPlace : Array (Maybe Paired), warmUps : General, coolDowns : General }


{-| Those of a kind without pairings, for every main block to pick from. For each time that one of them takes,
the longest first, it has all that take no longer.
-}
type alias General =
    List ( Int, Array Block )


general : Kind -> List Block -> General
general kind blocks =
    let
        timed : List ( Int, Block )
        timed =
            blocks
                |> List.filter (\block -> block.kind == kind && List.isEmpty block.pairings)
                |> List.map (\block -> ( Format.totalSeconds block.prescription.format, block ))
    in
    timed
        |> List.map (\( seconds, _ ) -> ( seconds, () ))
        |> Dict.fromList
        |> Dict.keys
        |> List.reverse
        |> List.map (\longest -> ( longest, timed |> List.filter (\( seconds, _ ) -> seconds <= longest) |> List.map Tuple.second |> Array.fromList ))


pickGeneral : Int -> Maybe Int -> General -> Maybe Block
pickGeneral number secondsLeft choices =
    choices
        |> List.filter (\( longest, _ ) -> secondsLeft |> Maybe.map (\seconds -> longest <= seconds) |> Maybe.withDefault True)
        |> List.head
        |> Maybe.andThen (\( _, blocks ) -> Array.get (modBy (max 1 (Array.length blocks)) number) blocks)


fittingVersion : WithSubstitutes.Index -> Filter -> Int -> Candidate -> Maybe Paired
fittingVersion index filter number candidate =
    case candidate of
        AsItIs asItIs ->
            if Filter.fitsBlock filter asItIs.block then
                Just asItIs

            else
                Nothing

        WithVersions block versions ->
            if Filter.fitsBesidesEquipment filter block then
                WithSubstitutes.version index { equipment = filter.equipment, number = number } versions

            else
                Nothing


{-| What matters most comes first, for as long as there is time: a warm-up, another main block, the
skills, and then a cool-down. A warm-up or a cool-down that is not paired with the main block has no pairings at all.
-}
composeAround : Paired -> Int -> Filter -> Shelf -> List Block
composeAround main number filter { byPlace, warmUps, coolDowns } =
    let
        fittingWith : Paired -> List Paired
        fittingWith { pairedWith } =
            List.filterMap (\place -> Array.get place byPlace |> Maybe.andThen identity) pairedWith

        withMain : List Paired
        withMain =
            fittingWith main

        pickWithTime : List Block -> List Paired -> Maybe Paired
        pickWithTime chosen =
            List.filter (\{ block } -> Filter.hasTimeFor filter (block :: chosen) && not (List.any (\{ id } -> id == block.id) chosen))
                >> pick number

        addSkill : Paired -> List Block -> List Block
        addSkill mainBlock chosen =
            fittingWith mainBlock
                |> List.filter (\{ block } -> block.kind == SkillBlock)
                |> pickWithTime chosen
                |> addTo chosen

        addPairedOrGeneral : Kind -> General -> List Block -> List Block
        addPairedOrGeneral kind others chosen =
            case List.filter (\{ block } -> block.kind == kind) withMain |> pickWithTime chosen of
                Nothing ->
                    pickGeneral number (Filter.secondsLeft filter chosen) others
                        |> Maybe.map (\block -> addInOrder block chosen)
                        |> Maybe.withDefault chosen

                found ->
                    addTo chosen found

        warmedUp : List Block
        warmedUp =
            addPairedOrGeneral WarmUp warmUps [ main.block ]

        otherMain : Maybe Paired
        otherMain =
            withMain
                |> List.filter (\{ block } -> Block.isMain block && block.kind /= main.block.kind)
                |> pickWithTime warmedUp

        mains : List Paired
        mains =
            case otherMain of
                Nothing ->
                    [ main ]

                Just other ->
                    if other.block.kind == Main Strength then
                        [ other, main ]

                    else
                        [ main, other ]
    in
    List.foldl addSkill (addTo warmedUp otherMain) mains |> addPairedOrGeneral CoolDown coolDowns


addTo : List Block -> Maybe Paired -> List Block
addTo chosen =
    Maybe.map (\{ block } -> addInOrder block chosen) >> Maybe.withDefault chosen


{-| Strength comes before a metcon, while you are fresh.
-}
addInOrder : Block -> List Block -> List Block
addInOrder block blocks =
    if block.kind == Main Strength then
        List.foldl Workout.insert [] (block :: blocks)

    else
        Workout.insert block blocks


pick : Int -> List a -> Maybe a
pick number items =
    items |> List.drop (modBy (max 1 (List.length items)) number) |> List.head


{-| Its id is what `find` puts it together from again. It starts with the separator, so that a workout of
a single block does not have the id of one in the library.
-}
fromBlocks : List Block -> Maybe Workout
fromBlocks blocks =
    Workout.arrange blocks
        |> Result.toMaybe
        |> Maybe.map
            (\arranged ->
                { id = String.join separator ("" :: List.map .id blocks)
                , name = List.filter Block.isMain blocks |> List.map .name |> String.join " and "
                , blocks = arranged
                , video = Nothing
                , sources = []
                , remix = Nothing
                }
            )


find : String -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Workout
find id library =
    String.split separator id
        |> List.filterMap (\blockId -> WithSubstitutes.find blockId library)
        |> fromBlocks
        |> Maybe.andThen (List.singleton >> ById.find id)


{-| The server allows it in no id, and leaves it as it is in an address, unlike a plus.
-}
separator : String
separator =
    "_"
