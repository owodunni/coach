module Workouts.WarmedUp exposing (Shelf, add, explainTime, find, hasWarmUp, idWithout, withAnother, without)

{-| A workout of today with a warm-up that Coach put in front of it. It is not saved: its id says what it is made of.
-}

import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Workout as Workout exposing (Original, Workout)


type alias Shelf =
    { filter : Filter, warmUps : List Block }


{-| A remix with other blocks than its original gets none: the athlete chose those. The number, such as the day,
says which of those that fit comes.
-}
add : Int -> Shelf -> Workout -> Workout
add number shelf workout =
    if hasWarmUp workout || Workout.hasOtherBlocks workout then
        workout

    else
        byPreference shelf (NonEmpty.toList workout.blocks)
            |> List.head
            |> Maybe.map (\fitting -> startWith (NonEmpty.getCycling number fitting) workout)
            |> Maybe.withDefault workout


{-| Those that are paired come first, and then the general ones. Before strength there always has to be one. When
there is no time for it, it comes on top, the shortest first.
-}
byPreference : Shelf -> List Block -> List (NonEmpty Block)
byPreference { filter, warmUps } blocks =
    let
        paired : List Block
        paired =
            List.filter (\warmUp -> List.any (Block.arePaired warmUp) blocks) warmUps

        general : List Block
        general =
            List.filter (.pairings >> List.isEmpty) warmUps

        withTime : List (NonEmpty Block)
        withTime =
            [ paired, general ] |> List.filterMap (List.filter (\warmUp -> Filter.hasTimeFor filter (warmUp :: blocks)) >> NonEmpty.fromList)
    in
    if List.isEmpty withTime && List.any (.kind >> (==) (Main Strength)) blocks then
        paired ++ general |> List.sortBy (.prescription >> .format >> Format.totalSeconds) |> List.map (\warmUp -> ( warmUp, [] ))

    else
        withTime


{-| The next that fits, in the place of the one that Coach put in it. One that you added yourself is yours to change.
-}
withAnother : (String -> Maybe Workout) -> Shelf -> Workout -> Maybe Workout
withAnother findWorkout shelf workout =
    chosenByCoach (NonEmpty.toList workout.blocks) workout.id
        |> Maybe.andThen
            (\{ warmUp, cold } ->
                findWorkout cold
                    |> Maybe.andThen
                        (\coldWorkout ->
                            let
                                fitting : List Block
                                fitting =
                                    byPreference shelf (NonEmpty.toList coldWorkout.blocks) |> List.concatMap NonEmpty.toList

                                place : Int
                                place =
                                    Workout.numberOfFirst (.id >> (==) warmUp) fitting
                            in
                            List.drop (place + 1) fitting
                                ++ List.take place fitting
                                |> List.head
                                |> Maybe.map (\next -> startWith next coldWorkout)
                        )
            )


{-| Says why there is none, or why the workout takes longer than the filter allows. When you changed today's workout,
you may have removed it yourself.
-}
explainTime : { filter : Filter, isChanged : Bool } -> Workout -> Maybe String
explainTime { filter, isChanged } workout =
    case filter.time of
        Just ((Minutes _) as time) ->
            if not (hasWarmUp workout || isChanged || Workout.hasOtherBlocks workout) then
                Just ("There is no time for a warm-up in " ++ Filter.timeName time ++ ".")

            else
                let
                    blocks : List Block
                    blocks =
                        NonEmpty.toList workout.blocks
                in
                if not (Filter.hasTimeFor filter blocks) && Filter.hasTimeFor filter (List.filter (.kind >> (/=) WarmUp) blocks) then
                    Just ("The warm-up comes on top of your " ++ Filter.timeName time ++ ".")

                else
                    Nothing

        _ ->
            Nothing


hasWarmUp : Workout -> Bool
hasWarmUp { blocks } =
    NonEmpty.toList blocks |> List.any (.kind >> (==) WarmUp)


startWith : Block -> Workout -> Workout
startWith warmUp workout =
    let
        toId : String -> String
        toId id =
            warmUp.id ++ separator ++ id

        ( first, others ) =
            workout.blocks
    in
    { workout
        | id = toId workout.id
        , blocks = ( warmUp, first :: others )
        , remix =
            workout.remix
                |> Maybe.map
                    (\{ original, changes } ->
                        { original = { original | id = toId original.id, blocks = Workout.named warmUp :: original.blocks }
                        , changes = List.map (Tuple.mapFirst ((+) 1)) changes
                        }
                    )
    }


find : { findWorkout : String -> Maybe Workout, findBlock : String -> Maybe Block } -> String -> Maybe Workout
find { findWorkout, findBlock } id =
    case parts id of
        Just { warmUp, workout } ->
            Maybe.map2 startWith (findBlock warmUp) (findWorkout workout)

        Nothing ->
            findWorkout id


{-| The original as it is without the warm-up that Coach put in it, once you removed that.
-}
without : { before : List Block, after : List Block } -> Original -> Original
without { before, after } original =
    case chosenByCoach before original.id of
        Just { warmUp, cold } ->
            if List.any (\{ id } -> id == warmUp) after then
                original

            else
                { original | id = cold, blocks = List.drop 1 original.blocks }

        Nothing ->
            original


{-| A composed workout can have one too, and is found by the blocks that are left.
-}
chosenByCoach : List Block -> String -> Maybe { warmUp : String, cold : String }
chosenByCoach blocks id =
    let
        ifWarmUp : String -> String -> Maybe { warmUp : String, cold : String }
        ifWarmUp warmUp cold =
            if List.any (\block -> block.id == warmUp && block.kind == WarmUp) blocks then
                Just { warmUp = warmUp, cold = cold }

            else
                Nothing
    in
    case String.split separator id of
        "" :: warmUp :: first :: others ->
            ifWarmUp warmUp (String.join separator ("" :: first :: others))

        warmUp :: first :: others ->
            ifWarmUp warmUp (String.join separator (first :: others))

        _ ->
            Nothing


idWithout : String -> String
idWithout id =
    parts id |> Maybe.map .workout |> Maybe.withDefault id


{-| The id of a composed workout starts with the separator, and no other id has it.
-}
parts : String -> Maybe { warmUp : String, workout : String }
parts id =
    case String.split separator id of
        "" :: _ ->
            Nothing

        warmUp :: first :: others ->
            Just { warmUp = warmUp, workout = String.join separator (first :: others) }

        _ ->
            Nothing


{-| The server allows it in no id.
-}
separator : String
separator =
    "_"
