module Workouts.Results exposing (DoneBlock, Results, decoder, encode, none, on, save)

{-| What you did, one result for each block. `Results.tla` models how they are saved. They are kept as
they were saved, so that one this version of the app cannot read is still there for the next.
-}

import Date exposing (Date)
import Dict
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import NonEmpty exposing (NonEmpty)
import Time
import Today.DateJson as DateJson
import Workouts.Attempt exposing (Attempt, Change(..))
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


{-| What you did on a day, the newest first. An exercise that is gone still has its name, and nothing
else. A result that this version cannot read is left out.
-}
on : Date -> List Exercise -> Results -> List BlockResult
on date exercises (Results results) =
    results
        |> List.filter (.about >> Maybe.map .date >> (==) (Just date))
        |> List.filterMap (.content >> Decode.decodeValue (resultDecoder exercises) >> Result.toMaybe)


resultDecoder : List Exercise -> Decoder BlockResult
resultDecoder exercises =
    Decode.map2 BlockResult
        (Decode.field "exerciseNames" (Decode.dict Decode.string)
            |> Decode.andThen (Dict.toList >> List.map goneExercise >> List.append exercises >> attemptDecoder)
        )
        (Decode.field "score" scoreDecoder)


goneExercise : ( String, String ) -> Exercise
goneExercise ( id, name ) =
    { id = id, name = name, equipment = [], summary = "", steps = [], skills = [], scalings = [], substitutes = [], video = Nothing, sources = [], zones = Nothing }


attemptDecoder : List Exercise -> Decoder Attempt
attemptDecoder exercises =
    let
        exercise : Decoder Exercise
        exercise =
            Exercises.Json.oneOf "exercise" .id exercises
    in
    Decode.map3 Attempt
        (Decode.field "block" (Workouts.Json.blockDecoder exercises))
        (Decode.field "picks" (Decode.list (Decode.map2 Tuple.pair (Decode.field "options" (Workouts.Json.nonEmptyDecoder exercise)) (Decode.field "picked" exercise))))
        (Decode.field "changes" (Decode.list (Decode.map2 Tuple.pair (Decode.field "exercise" exercise) (changeDecoder exercise))))


changeDecoder : Decoder Exercise -> Decoder Change
changeDecoder exercise =
    Workouts.Json.named "change"
        (Decode.field "type" Decode.string)
        (\change ->
            case change of
                "scaling" ->
                    Just (Decode.map Scale (Decode.field "how" Decode.string))

                "smallerTarget" ->
                    Just (Decode.map ScaleTo (Decode.field "targets" (Workouts.Json.nonEmptyDecoder Workouts.Json.targetDecoder)))

                "substitute" ->
                    Just (Decode.map2 SubstituteWith (Decode.field "timesAsMuch" Decode.float) (Decode.field "substitute" exercise))

                _ ->
                    Nothing
        )


scoreDecoder : Decoder Score
scoreDecoder =
    Workouts.Json.named "score"
        (Decode.field "type" Decode.string)
        (\score ->
            case score of
                "time" ->
                    Just (Decode.map Time (Decode.field "seconds" Decode.int))

                "stoppedByCap" ->
                    Just (Decode.map StoppedByCap progressDecoder)

                "stoppedEarly" ->
                    Just (Decode.map2 (\seconds rounds -> StoppedEarly { seconds = seconds, rounds = rounds }) (Decode.field "seconds" Decode.int) (Decode.field "rounds" Decode.int))

                "roundsAndReps" ->
                    Just (Decode.map RoundsAndReps progressDecoder)

                "heaviestLoad" ->
                    Just (Decode.map HeaviestLoad (Decode.field "kilograms" Decode.float))

                "completed" ->
                    Just (Decode.succeed Completed)

                _ ->
                    Nothing
        )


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
        , ( "workout", Encode.object [ ( "id", Encode.string workout.id ), ( "name", Encode.string workout.name ) ] )
        , ( "block", Workouts.Json.encodeBlock block )
        , ( "exerciseNames", exercisesIn result.attempt |> List.map (\{ id, name } -> ( id, name )) |> Dict.fromList |> Encode.dict identity Encode.string )
        , ( "picks", Encode.list encodePick picks )
        , ( "changes", Encode.list encodeChange changes )
        , ( "score", encodeScore result.score )
        , ( "splits", Encode.list Encode.int splits )
        ]


exercisesIn : Attempt -> List Exercise
exercisesIn { block, changes } =
    (Prescription.allSets block.prescription |> List.concatMap (.options >> NonEmpty.toList))
        ++ List.filterMap (Tuple.second >> substituteIn) changes


substituteIn : Change -> Maybe Exercise
substituteIn change =
    case change of
        Scale _ ->
            Nothing

        ScaleTo _ ->
            Nothing

        SubstituteWith _ exercise ->
            Just exercise


encodePick : ( NonEmpty Exercise, Exercise ) -> Value
encodePick ( options, picked ) =
    Encode.object
        [ ( "options", Encode.list (.id >> Encode.string) (NonEmpty.toList options) )
        , ( "picked", Encode.string picked.id )
        ]


encodeChange : ( Exercise, Change ) -> Value
encodeChange ( { id }, change ) =
    Encode.object
        (( "exercise", Encode.string id )
            :: (case change of
                    Scale how ->
                        [ ( "type", Encode.string "scaling" ), ( "how", Encode.string how ) ]

                    ScaleTo targets ->
                        [ ( "type", Encode.string "smallerTarget" ), ( "targets", Encode.list Workouts.Json.encodeTarget (NonEmpty.toList targets) ) ]

                    SubstituteWith timesAsMuch substitute ->
                        [ ( "type", Encode.string "substitute" ), ( "substitute", Encode.string substitute.id ), ( "timesAsMuch", Encode.float timesAsMuch ) ]
               )
        )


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
