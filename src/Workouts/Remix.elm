module Workouts.Remix exposing (Changes, Outcome(..), apply, changes, clearOptions, fromEditor, inBlock, nameOf, save, set, twin)

{-| A workout with your changes, saved as one of your own. It exists for as long as it differs from its original.
-}

import Distinct
import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block)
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
clearOptions number options picked =
    List.filter (\change -> NonEmpty.toList options |> List.all (\option -> Just option == picked || not (isFor number option change)))


{-| A change to an original makes a new remix, and a change to a remix is saved in it. One that is the same as
its original again is gone.
-}
apply : { newId : String, findWorkout : String -> Maybe Workout } -> Changes -> Workout -> Outcome
apply { newId, findWorkout } changed workout =
    if changed == changes workout then
        Unchanged

    else
        case workout.remix of
            Nothing ->
                Saved (renamed (Just workout) workout { workout | id = newId, remix = Just { original = { id = workout.id, name = workout.name }, changes = changed } })

            Just { original } ->
                let
                    after : Workout
                    after =
                        { workout | remix = Just { original = original, changes = changed } }
                in
                if isLike (findWorkout original.id) after then
                    BackTo { original = original.id }

                else
                    Saved (renamed (findWorkout original.id) workout after)


isLike : Maybe Workout -> Workout -> Bool
isLike original workout =
    List.isEmpty (changes workout) && Maybe.map blockIds original == Just (blockIds workout)


{-| The name follows what you change, until you give it one yourself.
-}
renamed : Maybe Workout -> Workout -> Workout -> Workout
renamed original before after =
    case original of
        Just found ->
            if after.name == nameOf found before then
                { after | name = nameOf found after }

            else
                after

        Nothing ->
            after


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

        inOriginal : Block -> Maybe Block
        inOriginal block =
            before |> List.filter (\other -> idBefore other == idBefore block) |> List.head

        with : List String
        with =
            List.map (Tuple.second >> describe) (changes workout)
                ++ List.concatMap (\block -> inOriginal block |> Maybe.map (\found -> describeEdit found block) |> Maybe.withDefault [ String.toLower block.name ]) after
                |> Distinct.by identity

        without : List String
        without =
            before
                |> List.concatMap
                    (\block ->
                        case List.filter (\other -> idBefore other == idBefore block) after of
                            [] ->
                                [ String.toLower block.name ]

                            found :: _ ->
                                if List.isEmpty (newIn block found) then
                                    newIn found block

                                else
                                    []
                    )
    in
    String.concat
        [ original.name
        , if List.isEmpty with then
            ""

          else if String.contains " with " original.name then
            ", " ++ listed with

          else
            " with " ++ listed with
        , if List.isEmpty without then
            ""

          else
            " without " ++ listed without
        , if List.length before == List.length after && Workout.timeNeeded original /= Workout.timeNeeded workout then
            " in " ++ Workout.timeNeeded workout

          else
            ""
        ]


listed : List String -> String
listed words =
    case List.reverse words of
        [] ->
            ""

        [ only ] ->
            only

        final :: others ->
            String.join ", " (List.reverse others) ++ " and " ++ final


describeEdit : Block -> Block -> List String
describeEdit before after =
    if before.prescription.rounds == after.prescription.rounds then
        if before.prescription.format == after.prescription.format || Format.totalSeconds before.prescription.format /= Format.totalSeconds after.prescription.format then
            []

        else
            [ "other rounds" ]

    else if not (List.isEmpty (newIn before after)) then
        newIn before after

    else if not (List.isEmpty (newIn after before)) then
        []

    else if List.map .target (Prescription.allSets before.prescription) /= List.map .target (Prescription.allSets after.prescription) then
        [ "other repetitions" ]

    else
        [ "other sets" ]


{-| The names of the exercises that only the second block has.
-}
newIn : Block -> Block -> List String
newIn before after =
    let
        exercises : Block -> List Exercise
        exercises =
            .prescription >> Prescription.allSets >> List.concatMap (.options >> NonEmpty.toList) >> Distinct.byId
    in
    exercises after
        |> List.filter (\{ id } -> not (List.any (\exercise -> exercise.id == id) (exercises before)))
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
        shown : List ( Int, Block )
        shown =
            NonEmpty.toList (Workout.blocksToDo before) |> List.indexedMap Tuple.pair

        numberBefore : Int -> Block -> Maybe Int
        numberBefore number block =
            case List.filter (Tuple.second >> (==) block) shown |> List.map Tuple.first of
                [] ->
                    Nothing

                numbers ->
                    if List.member number numbers then
                        Just number

                    else
                        List.head numbers

        restore : Int -> Block -> ( Block, List ( Exercise, Change ) )
        restore number block =
            numberBefore number block
                |> Maybe.andThen (\found -> NonEmpty.toList before.blocks |> List.drop found |> List.head |> Maybe.map (\untouched -> ( untouched, inBlock found before )))
                |> Maybe.withDefault ( block, [] )

        restored : List ( Block, List ( Exercise, Change ) )
        restored =
            List.indexedMap restore after
    in
    NonEmpty.fromList (List.map Tuple.first restored)
        |> Maybe.map
            (\blocks ->
                { before
                    | blocks = blocks
                    , remix =
                        before.remix
                            |> Maybe.map
                                (\remix -> { remix | changes = restored |> List.indexedMap (\number ( _, changed ) -> List.map (Tuple.pair number) changed) |> List.concat })
                }
            )


{-| What you made in the editor of a workout. The id is that of your own, a new one if it is not your own yet.
-}
save : { id : String, before : Maybe Workout, findWorkout : String -> Maybe Workout, findBlock : String -> Maybe Block } -> Workout -> Outcome
save { id, before, findWorkout, findBlock } workout =
    let
        original : Maybe { id : String, name : String }
        original =
            case before of
                Just found ->
                    if found.id == id then
                        Maybe.map .original found.remix

                    else
                        Just { id = found.id, name = found.name }

                Nothing ->
                    Nothing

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
            |> List.filter (\other -> other.id /= workout.id && withoutIds { other | id = workout.id } == withoutIds workout)
            |> List.head


{-| Each remix has ids of its own for the blocks that you changed.
-}
withoutIds : Workout -> Workout
withoutIds workout =
    { workout | blocks = NonEmpty.map (\block -> { block | id = idBefore block }) workout.blocks }


inBlock : Int -> Workout -> List ( Exercise, Change )
inBlock number =
    changes >> List.filter (Tuple.first >> (==) number) >> List.map Tuple.second
