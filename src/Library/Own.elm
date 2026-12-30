module Library.Own exposing (Own, decoder, describeWorkout, encode, isOwn, newId, none, read, removeBlock, removeExercise, removeWorkout, saveWorkout, sayWhenOwn)

{-| The workouts, blocks and exercises that the athlete made. They are kept as they were saved, so that one
this version of the app cannot read is still there for the next.
-}

import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Id exposing (BlockId, ExerciseId, Id, WorkoutId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Library.Collection exposing (Items)
import Workouts.Block exposing (Block)
import Workouts.Json
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


{-| The last id is never given again, or your history would mean another workout.
-}
type Own
    = Own Contents


type alias Contents =
    { lastId : Int
    , exercises : List (Saved Id.Exercise)
    , blocks : List (Saved Id.Block)
    , workouts : List (Saved Id.Workout)
    }


type alias Saved what =
    ( Id what, Value )


none : Own
none =
    Own { lastId = 0, exercises = [], blocks = [], workouts = [] }


prefix : String
prefix =
    "own-"


{-| The server refuses this prefix, so that nothing in the library ever has the id of your own.
-}
isOwn : Id what -> Bool
isOwn =
    Id.toString >> String.startsWith prefix


newId : Own -> WorkoutId
newId (Own { lastId }) =
    Id.fromString (prefix ++ String.fromInt (lastId + 1))


numberIn : WorkoutId -> Int
numberIn =
    Id.toString >> String.dropLeft (String.length prefix) >> String.toInt >> Maybe.withDefault 0


saveWorkout : Workout -> Own -> Own
saveWorkout workout (Own own) =
    Own { own | lastId = max own.lastId (numberIn workout.id), workouts = put workout.id (Workouts.Json.encode workout) own.workouts }


put : Id what -> Value -> List (Saved what) -> List (Saved what)
put id value saved =
    ( id, value ) :: remove id saved


removeExercise : ExerciseId -> Own -> Own
removeExercise id (Own own) =
    Own { own | exercises = remove id own.exercises }


removeBlock : BlockId -> Own -> Own
removeBlock id (Own own) =
    Own { own | blocks = remove id own.blocks }


removeWorkout : WorkoutId -> Own -> Own
removeWorkout id (Own own) =
    Own { own | workouts = remove id own.workouts }


remove : Id what -> List (Saved what) -> List (Saved what)
remove id =
    List.filter (Tuple.first >> (/=) id)


{-| Your own can use the equipment, exercises and blocks of the library. You cannot make equipment.
-}
read : Items -> Own -> Items
read library (Own own) =
    let
        exercises : List Exercise
        exercises =
            readable (Exercises.Json.decoder library.equipment) own.exercises |> Exercises.Json.link library.exercises

        blocks : List Block
        blocks =
            readable (Workouts.Json.blockDecoder (Exercises.Json.known "equipment" library.equipment) (exercises ++ library.exercises)) own.blocks
    in
    { equipment = []
    , exercises = exercises
    , blocks = blocks
    , workouts = readable (Workouts.Json.ownDecoder { exercises = exercises ++ library.exercises, blocks = blocks ++ library.blocks }) own.workouts
    }


readable : Decoder a -> List (Saved what) -> List a
readable itemDecoder =
    List.filterMap (Tuple.second >> Decode.decodeValue itemDecoder >> Result.toMaybe)


encode : Own -> Value
encode (Own { lastId, exercises, blocks, workouts }) =
    Encode.object
        [ ( "lastId", Encode.int lastId )
        , ( "exercises", Encode.list Tuple.second exercises )
        , ( "blocks", Encode.list Tuple.second blocks )
        , ( "workouts", Encode.list Tuple.second workouts )
        ]


decoder : Decoder Own
decoder =
    Decode.map4 Contents
        (Decode.field "lastId" Decode.int)
        (Decode.field "exercises" (Decode.list savedDecoder))
        (Decode.field "blocks" (Decode.list savedDecoder))
        (Decode.field "workouts" (Decode.list savedDecoder))
        |> Decode.map Own


savedDecoder : Decoder (Saved what)
savedDecoder =
    Decode.map2 Tuple.pair (Decode.field "id" Exercises.Json.idDecoder) Decode.value


{-| For a list that also has what everyone gets.
-}
sayWhenOwn : { a | id : Id what } -> String -> String
sayWhenOwn { id } detail =
    if isOwn id then
        "Your own · " ++ detail

    else
        detail


describeWorkout : Workout -> String
describeWorkout workout =
    if WorkoutId.isComposed workout.id then
        "Composed · " ++ Workout.describeWithNeeds workout

    else if Workout.yourRemix workout == Nothing then
        sayWhenOwn workout (Workout.describeWithNeeds workout)

    else
        "Your remix · " ++ Workout.describeWithNeeds workout
