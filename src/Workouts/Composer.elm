module Workouts.Composer exposing (Prepared, Wanted, compose, find, prepare, shelfFor)

{-| Puts new workouts together from the blocks, for a filter.
-}

import Array exposing (Array)
import ById
import Distinct
import Exercises.Exercise exposing (Exercise)
import Id exposing (ExerciseId, WorkoutId)
import NonEmpty
import Preferences.Preference exposing (Chosen)
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Filter as Filter exposing (Filter)
import Workouts.WithSubstitutes as WithSubstitutes exposing (Paired)
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId exposing (Made(..))


type Prepared
    = Prepared { index : WithSubstitutes.Index, blocks : List WithSubstitutes.Versions }


prepare : { library | exercises : List Exercise, blocks : List Block } -> Prepared
prepare library =
    let
        index : WithSubstitutes.Index
        index =
            WithSubstitutes.indexed library
    in
    Prepared { index = index, blocks = List.map (WithSubstitutes.versions index) library.blocks }


{-| The number, such as the day, changes which version of a block comes.
-}
type alias Wanted =
    { number : Int, filter : Filter, avoided : Chosen }


shelfFor : Wanted -> Prepared -> List Block
shelfFor wanted (Prepared { index, blocks }) =
    List.indexedMap Tuple.pair blocks
        |> List.filter (\( _, { block } ) -> not (Block.isMain block))
        |> List.filterMap (\( place, versions ) -> versionFor wanted index place versions |> Maybe.map .block)


versionFor : Wanted -> WithSubstitutes.Index -> Int -> WithSubstitutes.Versions -> Maybe Paired
versionFor { number, filter, avoided } index place versions =
    if Filter.fitsBesidesEquipment filter versions.block && not (List.member versions.block.id avoided.blocks) then
        WithSubstitutes.version index { possible = { equipment = filter.equipment, avoided = avoided.exercises }, number = number + place } versions

    else
        Nothing


{-| One workout for every main block that fits, unless it stays too short. The number, such as the day,
changes what comes with it, and which substitutes a metcon has. It only adds what still fits, so there is nothing
else to check in the end.
-}
compose : Wanted -> Prepared -> List Workout
compose ({ number, filter } as wanted) (Prepared { index, blocks }) =
    let
        byPlace : List (Maybe Paired)
        byPlace =
            List.indexedMap (versionFor wanted index) blocks

        fitting : List Paired
        fitting =
            List.filterMap identity byPlace

        general : Kind -> List Paired
        general kind =
            List.filter (\{ block } -> block.kind == kind && List.isEmpty block.pairings) fitting

        shelf : Shelf
        shelf =
            { byPlace = Array.fromList byPlace
            , warmUps = general WarmUp
            , coolDowns = general CoolDown
            }
    in
    Filter.perTime filter
        |> List.concatMap
            (\forTime ->
                fitting
                    |> List.filter (\{ block } -> Block.isMain block && block.company == filter.company && Filter.hasTimeFor forTime [ block ])
                    |> List.indexedMap (\place main -> composeAround main (number + place) forTime shelf)
                    |> List.filter (\composed -> Filter.fillsTime forTime composed && Filter.hasStyle filter composed)
            )
        |> List.filterMap fromBlocks
        |> Distinct.byId


{-| The blocks that fit, by their place in the library: there every main block finds what goes with it.
-}
type alias Shelf =
    { byPlace : Array (Maybe Paired), warmUps : List Paired, coolDowns : List Paired }


{-| What matters most comes first, for as long as there is time: a warm-up, another main block, the
skills, and then a cool-down. A warm-up or a cool-down that is not paired with the main block has no pairings at all.
-}
composeAround : Paired -> Int -> Filter -> Shelf -> List Block
composeAround main number filter { byPlace, warmUps, coolDowns } =
    let
        fittingWith : Paired -> List Paired
        fittingWith { pairedPlaces } =
            List.filterMap (\place -> Array.get place byPlace |> Maybe.andThen identity) pairedPlaces

        withMain : List Paired
        withMain =
            fittingWith main

        pickWithTime : List Block -> List Paired -> Maybe Paired
        pickWithTime chosen =
            let
                replaced : List ExerciseId
                replaced =
                    List.concatMap (.id >> BlockId.replacedIn) chosen

                canCome : Block -> Bool
                canCome block =
                    Filter.hasTimeFor filter (block :: chosen)
                        && not (List.any (\{ id } -> id == block.id) chosen)
                        && WithSubstitutes.canJoin replaced block
            in
            List.filter (.block >> canCome) >> pick number

        addSkill : Paired -> List Block -> List Block
        addSkill mainBlock chosen =
            fittingWith mainBlock
                |> List.filter (\{ block } -> block.kind == SkillBlock)
                |> pickWithTime chosen
                |> addTo chosen

        addPairedOrGeneral : Kind -> List Paired -> List Block -> List Block
        addPairedOrGeneral kind general chosen =
            [ List.filter (\{ block } -> block.kind == kind) withMain, general ]
                |> List.filterMap (pickWithTime chosen)
                |> List.head
                |> addTo chosen

        warmedUp : List Block
        warmedUp =
            addPairedOrGeneral WarmUp warmUps [ main.block ]

        otherMain : Maybe Paired
        otherMain =
            withMain
                |> List.filter (\{ block } -> Block.isMain block && block.kind /= main.block.kind && Filter.hasStyle filter [ main.block, block ])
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


{-| Its id is what `find` puts it together from again.
-}
fromBlocks : List Block -> Maybe Workout
fromBlocks blocks =
    Workout.arrange blocks
        |> Result.toMaybe
        |> Maybe.map
            (\arranged ->
                { id = WorkoutId.composed (NonEmpty.map .id arranged)
                , name = List.filter Block.isMain blocks |> List.map .name |> String.join " and "
                , blocks = arranged
                , video = Nothing
                , sources = []
                , remix = Nothing
                }
            )


find : WorkoutId -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Workout
find id library =
    case WorkoutId.read id of
        Composed blocks ->
            NonEmpty.toList blocks
                |> List.filterMap (\block -> WithSubstitutes.find block library)
                |> fromBlocks
                |> Maybe.andThen (List.singleton >> ById.find id)

        WarmedUp _ ->
            Nothing

        MadePossible _ ->
            Nothing

        AsSaved ->
            Nothing
