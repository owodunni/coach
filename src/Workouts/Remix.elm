module Workouts.Remix exposing (Changes, Outcome(..), apply, changes, clearOptions, fromEditor, nameAfter, save, set, twin)

{-| A workout with your changes, saved as one of your own. It exists for as long as it differs from its original.
-}

import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription
import Workouts.Set as Set
import Workouts.Workout as Workout exposing (Workout)


type alias Changes =
    List ( Int, ( Exercise, Change ) )


type Outcome
    = Unchanged
    | Saved Workout
    | BackTo { original : String }


changes : Workout -> Changes
changes { remix } =
    remix |> Maybe.map .changes |> Maybe.withDefault []


isFor : Int -> Exercise -> ( Int, ( Exercise, Change ) ) -> Bool
isFor number exercise ( block, ( changed, _ ) ) =
    block == number && changed.id == exercise.id


{-| Choosing something else for the same exercise keeps its place, and with it the name of the remix.
-}
set : Int -> Exercise -> Maybe Change -> Changes -> Changes
set number exercise chosen before =
    case chosen of
        Just change ->
            if List.any (isFor number exercise) before then
                List.map
                    (\each ->
                        if isFor number exercise each then
                            ( number, ( exercise, change ) )

                        else
                            each
                    )
                    before

            else
                before ++ [ ( number, ( exercise, change ) ) ]

        Nothing ->
            List.filter (isFor number exercise >> not) before


{-| A change to an option goes when you pick another.
-}
clearOptions : Int -> NonEmpty Exercise -> Maybe Exercise -> Changes -> Changes
clearOptions number options picked before =
    NonEmpty.toList options
        |> List.filter (Just >> (/=) picked)
        |> List.foldl (\option -> set number option Nothing) before


{-| A remix that is the same as its original again is gone.
-}
apply : { newId : String, findWorkout : String -> Maybe Workout } -> Changes -> Workout -> Outcome
apply { newId, findWorkout } changed workout =
    if changed == changes workout then
        Unchanged

    else
        let
            ( id, original ) =
                case workout.remix of
                    Just remix ->
                        ( workout.id, remix.original )

                    Nothing ->
                        ( newId, { id = workout.id, name = workout.name } )

            after : Workout
            after =
                { workout | id = id, remix = Just { original = original, changes = changed } }
        in
        if isLike (findWorkout original.id) after then
            BackTo { original = original.id }

        else
            Saved { after | name = nameAfter (findWorkout original.id) workout after }


isLike : Maybe Workout -> Workout -> Bool
isLike original workout =
    List.isEmpty (changes workout) && Maybe.map blockIds original == Just (blockIds workout)


{-| The name follows what you change, until you give it one yourself.
-}
nameAfter : Maybe Workout -> Workout -> Workout -> String
nameAfter original before after =
    case original of
        Just found ->
            if after.name == nameOf found before then
                nameOf found after

            else
                after.name

        Nothing ->
            after.name


blockIds : Workout -> List String
blockIds { blocks } =
    NonEmpty.toList blocks |> List.map .id


idBefore : Block -> String
idBefore { id, remixOf } =
    Maybe.withDefault id remixOf


{-| Such as “Cindy with ring rows in 15 min”.
-}
nameOf : Workout -> Workout -> String
nameOf original workout =
    let
        before : List Block
        before =
            NonEmpty.toList original.blocks

        after : List Block
        after =
            NonEmpty.toList workout.blocks

        with : List String
        with =
            List.map (Tuple.second >> describe) (changes workout)
                ++ List.concatMap (\block -> versionIn before block |> Maybe.map (\found -> describeEdit found block) |> Maybe.withDefault [ String.toLower block.name ]) after
                |> Distinct.by identity

        without : List String
        without =
            List.concatMap (\block -> versionIn after block |> Maybe.map (describeRemoved block) |> Maybe.withDefault [ String.toLower block.name ]) before
    in
    String.concat
        [ original.name
        , listed
            (if String.contains " with " original.name then
                ", "

             else
                " with "
            )
            with
        , listed " without " without
        , if List.length before == List.length after && Workout.timeNeeded original /= Workout.timeNeeded workout then
            " in " ++ Workout.timeNeeded workout

          else
            ""
        ]


versionIn : List Block -> Block -> Maybe Block
versionIn blocks block =
    List.filter (idBefore >> (==) (idBefore block)) blocks |> List.head


listed : String -> List String -> String
listed preposition words =
    case List.reverse words of
        [] ->
            ""

        [ only ] ->
            preposition ++ only

        final :: others ->
            preposition ++ String.join ", " (List.reverse others) ++ " and " ++ final


describeEdit : Block -> Block -> List String
describeEdit before after =
    let
        ( old, new ) =
            ( before.prescription, after.prescription )
    in
    if old.rounds == new.rounds then
        if old.format /= new.format && Format.totalSeconds old.format == Format.totalSeconds new.format then
            [ "other rounds" ]

        else
            []

    else if List.isEmpty (exercisesOnlyInSecond before after ++ exercisesOnlyInSecond after before) then
        if List.map .target (Prescription.allSets old) /= List.map .target (Prescription.allSets new) then
            [ "other repetitions" ]

        else
            [ "other sets" ]

    else
        exercisesOnlyInSecond before after


describeRemoved : Block -> Block -> List String
describeRemoved before after =
    if List.isEmpty (exercisesOnlyInSecond before after) then
        exercisesOnlyInSecond after before

    else
        []


exercisesOnlyInSecond : Block -> Block -> List String
exercisesOnlyInSecond before after =
    Prescription.allSets after.prescription
        |> List.concatMap (.options >> NonEmpty.toList)
        |> Distinct.byId
        |> List.filter (\{ id } -> not (Block.uses id before))
        |> List.map (.name >> String.toLower)


describe : ( Exercise, Change ) -> String
describe ( { name }, change ) =
    case change of
        Scale "lighter" ->
            "lighter " ++ String.toLower name

        Scale how ->
            String.toLower name ++ " " ++ how

        ScaleTo ( target, _ ) ->
            if Set.isReps target then
                "fewer " ++ String.toLower name

            else
                "less " ++ String.toLower name

        SubstituteWith _ substitute ->
            String.toLower substitute.name


{-| The editor shows the blocks with their changes. Those that you leave alone still have the changes afterwards, to
undo in the briefing.
-}
fromEditor : Workout -> List Block -> Maybe Workout
fromEditor before after =
    let
        shown : List ( Block, ( Block, List ( Exercise, Change ) ) )
        shown =
            NonEmpty.indexedMap (\number block -> ( block, Workout.changesIn number before )) before.blocks
                |> NonEmpty.toList
                |> List.map2 Tuple.pair (NonEmpty.toList (Workout.blocksToDo before))

        restore : Int -> Block -> ( Block, List ( Exercise, Change ) )
        restore number block =
            List.take 1 (List.drop number shown)
                ++ shown
                |> List.filter (Tuple.first >> (==) block)
                |> List.head
                |> Maybe.map Tuple.second
                |> Maybe.withDefault ( block, [] )

        withBlocks : NonEmpty ( Block, List ( Exercise, Change ) ) -> Workout
        withBlocks restored =
            { before
                | blocks = NonEmpty.map Tuple.first restored
                , remix = before.remix |> Maybe.map (\remix -> { remix | changes = NonEmpty.indexedMap (\number -> Tuple.second >> List.map (Tuple.pair number)) restored |> NonEmpty.toList |> List.concat })
            }
    in
    NonEmpty.fromList after |> Maybe.map (NonEmpty.indexedMap restore >> withBlocks)


{-| The id is a new one if the workout is not your own yet.
-}
save : { id : String, before : Maybe Workout, findWorkout : String -> Maybe Workout, findBlock : String -> Maybe Block } -> Workout -> Outcome
save { id, before, findWorkout, findBlock } workout =
    let
        original : Maybe { id : String, name : String }
        original =
            before
                |> Maybe.andThen
                    (\found ->
                        if found.id == id then
                            Maybe.map .original found.remix

                        else
                            Just { id = found.id, name = found.name }
                    )

        settled : Workout
        settled =
            { workout
                | blocks = settle id findBlock workout.blocks
                , remix = original |> Maybe.map (\found -> { original = found, changes = changes workout })
            }
    in
    if Just { settled | id = workout.id, remix = workout.remix } == before then
        Unchanged

    else
        case original of
            Just found ->
                if isLike (findWorkout found.id) settled && settled.name == found.name then
                    BackTo { original = found.id }

                else
                    Saved { settled | id = id }

            Nothing ->
                Saved { settled | id = id }


{-| A block that you changed is only for this workout. One that is the same as before again is no longer changed.
-}
settle : String -> (String -> Maybe Block) -> NonEmpty Block -> NonEmpty Block
settle workoutId findBlock blocks =
    let
        prefix : String
        prefix =
            workoutId ++ "-"

        lastNumber : Int
        lastNumber =
            NonEmpty.toList blocks
                |> List.filterMap (.id >> String.split prefix >> List.drop 1 >> List.head >> Maybe.andThen String.toInt)
                |> List.maximum
                |> Maybe.withDefault 0

        settled : Int -> Block -> Block
        settled index block =
            case findBlock (idBefore block) of
                Just found ->
                    if found.prescription == block.prescription then
                        found

                    else if block.remixOf == Nothing then
                        { block | id = prefix ++ String.fromInt (lastNumber + index + 1), remixOf = Just block.id }

                    else
                        block

                Nothing ->
                    block
    in
    NonEmpty.indexedMap settled blocks


{-| Another remix that is the same, so that making the same change again does not fill your list.
-}
twin : List Workout -> Workout -> Maybe Workout
twin workouts workout =
    if workout.remix == Nothing then
        Nothing

    else
        workouts
            |> List.filter (\other -> other.id /= workout.id && withOriginalBlockIds { other | id = workout.id } == withOriginalBlockIds workout)
            |> List.head


withOriginalBlockIds : Workout -> Workout
withOriginalBlockIds workout =
    { workout | blocks = NonEmpty.map (\block -> { block | id = idBefore block }) workout.blocks }
