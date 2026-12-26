module Library.Own exposing (Own, decoder, describeWorkout, encode, idToSave, isOwn, newId, none, read, removeBlock, removeExercise, removeWorkout, saveBlock, saveExercise, saveWorkout, sayWhenOwn)

{-| The workouts, blocks and exercises that the athlete made. They are kept as they were saved, so that one
this version of the app cannot read is still there for the next.
-}

import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Library.Collection exposing (Items)
import NonEmpty
import Workouts.Block exposing (Block)
import Workouts.Json
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Workout)


{-| The last id is never given again, or an old pairing would mean another block.
-}
type Own
    = Own Contents


type alias Contents =
    { lastId : Int
    , exercises : List Saved
    , blocks : List Saved
    , workouts : List Saved
    }


type alias Saved =
    ( String, Value )


none : Own
none =
    Own { lastId = 0, exercises = [], blocks = [], workouts = [] }


prefix : String
prefix =
    "own-"


{-| The server refuses this prefix, so that nothing in the library ever has the id of your own.
-}
isOwn : String -> Bool
isOwn =
    String.startsWith prefix


newId : Own -> String
newId (Own { lastId }) =
    prefix ++ String.fromInt (lastId + 1)


idToSave : { a | id : String } -> Own -> String
idToSave { id } own =
    if isOwn id then
        id

    else
        newId own


numberIn : String -> Int
numberIn =
    String.dropLeft (String.length prefix) >> String.toInt >> Maybe.withDefault 0


saveExercise : Exercise -> Own -> Own
saveExercise exercise (Own own) =
    Own { own | lastId = max own.lastId (numberIn exercise.id), exercises = put exercise.id (Exercises.Json.encode exercise) own.exercises }


saveBlock : Block -> Own -> Own
saveBlock block (Own own) =
    Own { own | lastId = max own.lastId (numberIn block.id), blocks = put block.id (Workouts.Json.encodeBlock block) own.blocks }


{-| A block with substitutes is in no library, so it becomes one of your own too. Not that of a remix, because it would
stay behind when you change the remix back.
-}
saveWorkout : Workout -> Own -> Own
saveWorkout workout (Own own) =
    let
        saved : Own
        saved =
            Own { own | lastId = max own.lastId (numberIn workout.id), workouts = put workout.id (Workouts.Json.encode workout) own.workouts }
    in
    case NonEmpty.toList workout.blocks |> List.filter (\block -> workout.remix == Nothing && WithSubstitutes.has block) of
        [] ->
            saved

        changed :: _ ->
            let
                keep : Block -> Block
                keep block =
                    if block.id == changed.id then
                        { block | id = newId saved }

                    else
                        block
            in
            saveWorkout { workout | blocks = NonEmpty.map keep workout.blocks } (saveBlock (keep changed) saved)


put : String -> Value -> List Saved -> List Saved
put id value saved =
    ( id, value ) :: remove id saved


removeExercise : String -> Own -> Own
removeExercise id (Own own) =
    Own { own | exercises = remove id own.exercises }


removeBlock : String -> Own -> Own
removeBlock id (Own own) =
    Own { own | blocks = remove id own.blocks }


removeWorkout : String -> Own -> Own
removeWorkout id (Own own) =
    Own { own | workouts = remove id own.workouts }


remove : String -> List Saved -> List Saved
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
            readable (Workouts.Json.blockDecoder (exercises ++ library.exercises)) own.blocks
    in
    { equipment = []
    , exercises = exercises
    , blocks = blocks
    , workouts = readable (Workouts.Json.ownDecoder { exercises = exercises ++ library.exercises, blocks = blocks ++ library.blocks }) own.workouts
    }


readable : Decoder a -> List Saved -> List a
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


savedDecoder : Decoder Saved
savedDecoder =
    Decode.map2 Tuple.pair (Decode.field "id" Decode.string) Decode.value


{-| For a list that also has what everyone gets.
-}
sayWhenOwn : { a | id : String } -> String -> String
sayWhenOwn { id } detail =
    if isOwn id then
        "Your own · " ++ detail

    else
        detail


describeWorkout : Workout -> String
describeWorkout workout =
    if workout.remix == Nothing then
        sayWhenOwn workout (Workout.describeWithNeeds workout)

    else
        "Your remix · " ++ Workout.describeWithNeeds workout
