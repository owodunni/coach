module Workouts.WarmedUp exposing (Shelf, add, addAgain, explainTime, find, fitting, hasWarmUp, idWithout, withAnother, without)

{-| A workout of today with a warm-up that Coach put in front of it. It is not saved: its id says what it is made of.
-}

import Id exposing (BlockId, WorkoutId)
import List.Extra as List
import Named
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout as Workout exposing (Original, Workout)
import Workouts.WorkoutId as WorkoutId exposing (Made(..))


{-| The blocks that Coach can put in a workout, besides its main blocks.
-}
type alias Shelf =
    { filter : Filter, blocks : List Block }


{-| A remix with other blocks than its original gets none: the athlete chose those.
-}
add : Int -> Shelf -> Workout -> Workout
add number shelf workout =
    if hasWarmUp workout || Workout.hasOtherBlocks workout then
        workout

    else
        addAgain number shelf workout


{-| For one that had a warm-up. The number, such as the day, says which of those that fit comes.
-}
addAgain : Int -> Shelf -> Workout -> Workout
addAgain number shelf workout =
    byPreference shelf (NonEmpty.toList workout.blocks)
        |> List.head
        |> Maybe.map (\best -> startWith (NonEmpty.getCycling number best) workout)
        |> Maybe.withDefault workout


{-| Before strength there always has to be one. Only a filter that leaves them out
comes before that. When there is no time for it, it comes on top, the shortest first.
-}
byPreference : Shelf -> List Block -> List (NonEmpty Block)
byPreference shelf blocks =
    let
        withTime : List (NonEmpty Block)
        withTime =
            fitting shelf WarmUp blocks
    in
    if List.isEmpty withTime && List.any (.kind >> (==) (Main Strength)) blocks then
        ofKind shelf WarmUp blocks |> List.concat |> List.sortBy (.prescription >> .format >> Format.totalSeconds) |> List.map (\warmUp -> ( warmUp, [] ))

    else
        withTime


{-| Of one kind, for a workout with these blocks, as long as there is time.
-}
fitting : Shelf -> Kind -> List Block -> List (NonEmpty Block)
fitting shelf kind blocks =
    ofKind shelf kind blocks |> List.filterMap (List.filter (\block -> Filter.fillsTime shelf.filter (block :: blocks)) >> NonEmpty.fromList)


{-| Those that are paired come first, and then the general ones. Practice is always for something.
-}
ofKind : Shelf -> Kind -> List Block -> List (List Block)
ofKind shelf kind blocks =
    let
        found : List Block
        found =
            List.filter (.kind >> (==) kind) shelf.blocks
    in
    [ List.filter (\block -> List.any (Block.arePaired block) blocks) found
    , List.filter (\block -> List.isEmpty block.pairings && block.kind /= SkillBlock) found
    ]


{-| The next that fits, in the place of the one that Coach put in it. One that you added yourself is yours to change.
-}
withAnother : (WorkoutId -> Maybe Workout) -> Shelf -> Workout -> Maybe Workout
withAnother findWorkout shelf workout =
    chosenByCoach (NonEmpty.toList workout.blocks) workout.id
        |> Maybe.andThen
            (\{ warmUp, cold } ->
                findWorkout cold
                    |> Maybe.andThen
                        (\coldWorkout ->
                            let
                                all : List Block
                                all =
                                    byPreference shelf (NonEmpty.toList coldWorkout.blocks) |> List.concatMap NonEmpty.toList

                                place : Int
                                place =
                                    List.numberOfFirst (.id >> (==) warmUp) all
                            in
                            List.drop (place + 1) all
                                ++ List.take place all
                                |> List.head
                                |> Maybe.map (\next -> startWith next coldWorkout)
                        )
            )


{-| Says why there is none, or why the workout takes longer than the filter allows, unless the filter leaves out warm-ups. When you changed today's workout,
you may have removed it yourself.
-}
explainTime : { filter : Filter, isChanged : Bool } -> Workout -> Maybe String
explainTime { filter, isChanged } workout =
    let
        blocks : List Block
        blocks =
            NonEmpty.toList workout.blocks
    in
    case Filter.shortestLimitFor filter (List.filter (.kind >> (/=) WarmUp) blocks) of
        Just minutes ->
            if Filter.allows filter WarmUp && not (hasWarmUp workout || isChanged || Workout.hasOtherBlocks workout) then
                Just ("No warm-up fits in " ++ String.fromInt minutes ++ " min.")

            else if Filter.hasTimeFor { filter | times = [ Filter.UpTo minutes ] } blocks || Filter.fillsTime filter blocks then
                Nothing

            else
                Just ("The warm-up comes on top of your " ++ String.fromInt minutes ++ " min.")

        Nothing ->
            Nothing


hasWarmUp : Workout -> Bool
hasWarmUp { blocks } =
    NonEmpty.toList blocks |> List.any (.kind >> (==) WarmUp)


startWith : Block -> Workout -> Workout
startWith warmUp workout =
    let
        toId : WorkoutId -> WorkoutId
        toId =
            WorkoutId.withWarmUp warmUp.id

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
                        { original = { original | id = toId original.id, blocks = Named.from warmUp :: original.blocks }
                        , changes = List.map (Tuple.mapFirst ((+) 1)) changes
                        }
                    )
    }


find : { findWorkout : WorkoutId -> Maybe Workout, findBlock : BlockId -> Maybe Block } -> WorkoutId -> Maybe Workout
find { findWorkout, findBlock } id =
    case WorkoutId.read id of
        WarmedUp { warmUp, workout } ->
            Maybe.map2 startWith (findBlock warmUp) (findWorkout workout)

        MadePossible _ ->
            findWorkout id

        Composed _ ->
            findWorkout id

        AsSaved ->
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


{-| A composed workout can start with one too. It says that this one is left out, so that it is still the same workout.
-}
chosenByCoach : List Block -> WorkoutId -> Maybe { warmUp : BlockId, cold : WorkoutId }
chosenByCoach blocks id =
    let
        ifWarmUp : BlockId -> WorkoutId -> Maybe { warmUp : BlockId, cold : WorkoutId }
        ifWarmUp warmUp cold =
            if List.any (\block -> block.id == warmUp && block.kind == WarmUp) blocks then
                Just { warmUp = warmUp, cold = cold }

            else
                Nothing

        ifComposed : Maybe { warmUp : BlockId, cold : WorkoutId }
        ifComposed =
            WorkoutId.firstComposed id |> Maybe.andThen (\first -> ifWarmUp first (WorkoutId.withBlock { block = first, by = Nothing } id))
    in
    case WorkoutId.read id of
        WarmedUp { warmUp, workout } ->
            ifWarmUp warmUp workout

        Composed _ ->
            ifComposed

        MadePossible _ ->
            ifComposed

        AsSaved ->
            Nothing


idWithout : WorkoutId -> WorkoutId
idWithout id =
    case WorkoutId.read id of
        WarmedUp { workout } ->
            workout

        MadePossible _ ->
            id

        Composed _ ->
            id

        AsSaved ->
            id
