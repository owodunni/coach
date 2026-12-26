module Workouts.Remix exposing (Changes, Outcome(..), apply, changes, clearOptions, editedTo, inBlock, set, twin)

{-| A workout with your changes, saved as one of your own. It exists for as long as it differs from its original.
-}

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block)
import Workouts.Set as Set
import Workouts.Workout exposing (Remix, Workout)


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
                Saved (rename { workout | id = newId, remix = Just { original = { id = workout.id, name = workout.name }, changes = changed } })

            Just { original } ->
                if List.isEmpty changed && Maybe.map blockIds (findWorkout original.id) == Just (blockIds workout) then
                    BackTo { original = original.id }

                else if workout.name == nameFor original.name (changes workout) then
                    Saved (rename { workout | remix = Just { original = original, changes = changed } })

                else
                    Saved { workout | remix = Just { original = original, changes = changed } }


blockIds : Workout -> List String
blockIds { blocks } =
    NonEmpty.toList blocks |> List.map .id


rename : Workout -> Workout
rename workout =
    { workout | name = workout.remix |> Maybe.map (\{ original } -> nameFor original.name (changes workout)) |> Maybe.withDefault workout.name }


nameFor : String -> Changes -> String
nameFor original changed =
    let
        joined : String
        joined =
            if String.contains " with " original then
                ", "

            else
                " with "
    in
    case List.map (Tuple.second >> describe) changed |> List.reverse of
        [] ->
            original

        [ only ] ->
            original ++ joined ++ only

        final :: others ->
            original ++ joined ++ String.join ", " (List.reverse others) ++ " and " ++ final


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


{-| The blocks can have been moved, added or removed in the editor. Each change stays with its block.
-}
editedTo : List Block -> Workout -> Maybe Remix
editedTo after workout =
    let
        before : List String
        before =
            blockIds workout

        newNumber : Int -> Maybe Int
        newNumber number =
            let
                places : List Int
                places =
                    after
                        |> List.indexedMap Tuple.pair
                        |> List.filter (\( _, { id } ) -> Just id == List.head (List.drop number before))
                        |> List.map Tuple.first
            in
            if List.member number places then
                Just number

            else
                List.head places
    in
    workout.remix
        |> Maybe.map (\remix -> { remix | changes = remix.changes |> List.filterMap (\( number, change ) -> newNumber number |> Maybe.map (\found -> ( found, change ))) })


{-| Another remix that is the same, so that making the same change again does not fill your list.
-}
twin : List Workout -> Workout -> Maybe Workout
twin workouts workout =
    if workout.remix == Nothing then
        Nothing

    else
        workouts
            |> List.filter (\other -> other.id /= workout.id && { other | id = workout.id } == workout)
            |> List.head


inBlock : Int -> Workout -> List ( Exercise, Change )
inBlock number =
    changes >> List.filter (Tuple.first >> (==) number) >> List.map Tuple.second
