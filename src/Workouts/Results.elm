module Workouts.Results exposing (DoneBlock, Results, SavedResult, blockDecoder, decoder, encode, none, on, read, save)

{-| What you did, one result for each block. `Results.tla` models how they are saved. They are kept as
they were saved, so that one this version of the app cannot read is still there for the next.
-}

import ById exposing (ById)
import Date exposing (Date)
import Dict
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Id exposing (WorkoutId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import NonEmpty exposing (NonEmpty)
import Time
import Today.DateJson as DateJson
import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block exposing (Block)
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Json
import Workouts.Prescription as Prescription
import Workouts.Score exposing (Progress, Score(..))
import Workouts.Workout exposing (Workout)


{-| The newest comes first.
-}
type Results
    = Results (List Saved)


type alias Saved =
    { about : Maybe { startedAt : Int, date : Date }
    , content : Value
    }


type alias DoneBlock =
    { startedAt : Time.Posix
    , workout : Workout
    , result : BlockResult
    , splits : List Int
    }


{-| As it can be read again.
-}
type alias SavedResult =
    { startedAt : Int, date : Date, workout : WorkoutId, result : BlockResult }


none : Results
none =
    Results []


{-| It replaces what was saved before of the same block, but keeps its date: a block can go on past
midnight.
-}
save : Date -> DoneBlock -> Results -> Results
save today done (Results results) =
    let
        startedAt : Int
        startedAt =
            Time.posixToMillis done.startedAt

        ( before, others ) =
            List.partition (.about >> Maybe.map .startedAt >> (==) (Just startedAt)) results

        date : Date
        date =
            List.head before |> Maybe.andThen .about |> Maybe.map .date |> Maybe.withDefault today
    in
    Results ({ about = Just { startedAt = startedAt, date = date }, content = encodeDone date done } :: others)


encode : Results -> Value
encode (Results results) =
    Encode.list .content results


decoder : Decoder Results
decoder =
    Decode.map2 Saved
        (Decode.maybe
            (Decode.map2 (\startedAt date -> { startedAt = startedAt, date = date })
                (Decode.field "startedAt" Decode.int)
                (Decode.field "date" DateJson.decoder)
            )
        )
        Decode.value
        |> Decode.list
        |> Decode.map Results


{-| What you did on a day, the newest first.
-}
on : Date -> List Exercise -> Results -> List BlockResult
on date exercises (Results results) =
    results
        |> List.filter (.about >> Maybe.map .date >> (==) (Just date))
        |> Results
        |> read exercises
        |> List.map .result


{-| An exercise that is gone still has its name, and nothing else. A result that this version cannot read is left out.
-}
read : List Exercise -> Results -> List SavedResult
read exercises (Results results) =
    let
        decodeResult : Decoder SavedResult
        decodeResult =
            resultDecoder { exercises = exercises, byId = ById.from exercises }
    in
    List.filterMap (.content >> Decode.decodeValue decodeResult >> Result.toMaybe) results


{-| Looking first among the exercises that it names keeps this fast for years of results.
-}
resultDecoder : { exercises : List Exercise, byId : ById Id.Exercise Exercise } -> Decoder SavedResult
resultDecoder { exercises, byId } =
    let
        findOrMake : ( String, String ) -> Exercise
        findOrMake ( id, name ) =
            ById.get (Id.fromString id) byId |> Maybe.withDefault (goneExercise id name)
    in
    Decode.map4 SavedResult
        (Decode.field "startedAt" Decode.int)
        (Decode.field "date" DateJson.decoder)
        (Decode.field "workout" (Decode.map .id Exercises.Json.namedDecoder))
        (Decode.map2 BlockResult
            (Decode.field "exerciseNames" (Decode.dict Decode.string)
                |> Decode.andThen
                    (\names ->
                        let
                            named : List Exercise
                            named =
                                Dict.toList names |> List.map findOrMake
                        in
                        Decode.oneOf [ attemptDecoder named, Decode.lazy (\_ -> attemptDecoder (named ++ exercises)) ]
                    )
            )
            (Decode.field "score" scoreDecoder)
        )


goneExercise : String -> String -> Exercise
goneExercise id name =
    { id = Id.fromString id, name = name, equipment = [], summary = "", steps = [], skills = [], scalings = [], substitutes = [], video = Nothing, sources = [], zones = Nothing }


{-| Nothing shows what you needed for a result, so its id is enough.
-}
goneEquipment : Decoder Equipment
goneEquipment =
    Decode.map (\id -> { id = Id.fromString id, name = id, group = { id = Id.fromString "", name = "", position = 0 } }) Decode.string


blockDecoder : List Exercise -> Decoder Block
blockDecoder =
    Workouts.Json.blockDecoder goneEquipment


attemptDecoder : List Exercise -> Decoder Attempt
attemptDecoder exercises =
    let
        exercise : Decoder Exercise
        exercise =
            Exercises.Json.known "exercise" exercises
    in
    Decode.map3 Attempt
        (Decode.field "block" (blockDecoder exercises))
        (Decode.field "picks" (Decode.list (Decode.map2 Tuple.pair (Decode.field "options" (Workouts.Json.nonEmptyDecoder exercise)) (Decode.field "picked" exercise))))
        (Decode.field "changes" (Decode.list (Decode.map2 Tuple.pair (Decode.field "exercise" exercise) (Workouts.Json.changeDecoder exercise))))


scoreDecoder : Decoder Score
scoreDecoder =
    Workouts.Json.variant "score"
        [ ( "time", Decode.map Time (Decode.field "seconds" Decode.int) )
        , ( "stoppedByCap", Decode.map StoppedByCap progressDecoder )
        , ( "stoppedEarly", Decode.map2 (\seconds rounds -> StoppedEarly { seconds = seconds, rounds = rounds }) (Decode.field "seconds" Decode.int) (Decode.field "rounds" Decode.int) )
        , ( "roundsAndReps", Decode.map RoundsAndReps progressDecoder )
        , ( "heaviestLoad", Decode.map HeaviestLoad (Decode.field "kilograms" Decode.float) )
        , ( "completed", Decode.succeed Completed )
        ]


progressDecoder : Decoder Progress
progressDecoder =
    Decode.map2 Progress (Decode.field "rounds" Decode.int) (Decode.field "extraReps" Decode.int)


{-| With the block as it was, and the names of its exercises: both can change or be deleted later.
-}
encodeDone : Date -> DoneBlock -> Value
encodeDone date { startedAt, workout, result, splits } =
    let
        { block, picks, changes } =
            result.attempt
    in
    Encode.object
        [ ( "startedAt", Encode.int (Time.posixToMillis startedAt) )
        , ( "date", DateJson.encode date )
        , ( "workout", Exercises.Json.encodeNamed workout )
        , ( "block", Workouts.Json.encodeBlock block )
        , ( "exerciseNames", exercisesIn result.attempt |> List.map (\{ id, name } -> ( Id.toString id, name )) |> Dict.fromList |> Encode.dict identity Encode.string )
        , ( "picks", Encode.list encodePick picks )
        , ( "changes", Encode.list (Workouts.Json.encodeChange >> Encode.object) changes )
        , ( "score", encodeScore result.score )
        , ( "splits", Encode.list Encode.int splits )
        ]


exercisesIn : Attempt -> List Exercise
exercisesIn { block, changes } =
    Prescription.exercises block.prescription
        ++ List.filterMap (Tuple.second >> Attempt.substituteIn) changes


encodePick : ( NonEmpty Exercise, Exercise ) -> Value
encodePick ( options, picked ) =
    Encode.object
        [ ( "options", Encode.list (.id >> Exercises.Json.encodeId) (NonEmpty.toList options) )
        , ( "picked", Exercises.Json.encodeId picked.id )
        ]


encodeScore : Score -> Value
encodeScore score =
    case score of
        Time seconds ->
            Workouts.Json.encodeVariant "time" [ ( "seconds", Encode.int seconds ) ]

        StoppedByCap progress ->
            Workouts.Json.encodeVariant "stoppedByCap" (encodeProgress progress)

        StoppedEarly { seconds, rounds } ->
            Workouts.Json.encodeVariant "stoppedEarly" [ ( "seconds", Encode.int seconds ), ( "rounds", Encode.int rounds ) ]

        RoundsAndReps progress ->
            Workouts.Json.encodeVariant "roundsAndReps" (encodeProgress progress)

        HeaviestLoad kilograms ->
            Workouts.Json.encodeVariant "heaviestLoad" [ ( "kilograms", Encode.float kilograms ) ]

        Completed ->
            Workouts.Json.encodeVariant "completed" []


encodeProgress : Progress -> List ( String, Value )
encodeProgress { rounds, extraReps } =
    [ ( "rounds", Encode.int rounds ), ( "extraReps", Encode.int extraReps ) ]
