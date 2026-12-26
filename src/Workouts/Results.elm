module Workouts.Results exposing (DoneBlock, Results, decoder, encode, none, save)

{-| What you did, one result for each block. `Results.tla` models how they are saved. They are kept as
they were saved, so that one this version of the app cannot read is still there for the next.
-}

import Date exposing (Date)
import Dict
import Exercises.Exercise exposing (Exercise)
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

                    SubstituteWith timesAsMuch substitute ->
                        [ ( "type", Encode.string "substitute" ), ( "substitute", Encode.string substitute.id ), ( "timesAsMuch", Encode.float timesAsMuch ) ]
               )
        )


encodeScore : Score -> Value
encodeScore score =
    case score of
        Time seconds ->
            encodeVariant "time" [ ( "seconds", Encode.int seconds ) ]

        StoppedByCap progress ->
            encodeVariant "stoppedByCap" (encodeProgress progress)

        StoppedEarly { seconds, rounds } ->
            encodeVariant "stoppedEarly" [ ( "seconds", Encode.int seconds ), ( "rounds", Encode.int rounds ) ]

        RoundsAndReps progress ->
            encodeVariant "roundsAndReps" (encodeProgress progress)

        HeaviestLoad kilograms ->
            encodeVariant "heaviestLoad" [ ( "kilograms", Encode.float kilograms ) ]

        Completed ->
            encodeVariant "completed" []


encodeProgress : Progress -> List ( String, Value )
encodeProgress { rounds, extraReps } =
    [ ( "rounds", Encode.int rounds ), ( "extraReps", Encode.int extraReps ) ]


encodeVariant : String -> List ( String, Value ) -> Value
encodeVariant variant fields =
    Encode.object (( "type", Encode.string variant ) :: fields)
