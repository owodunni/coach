module Today.Choices exposing (Choices, among, decoder, encode, forDay, isFor)

{-| The workouts that today's is picked from. They are chosen once a day, so that a workout that
you make or download does not change what today's is.
-}

import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Workouts.Workout exposing (Workout)


type Choices
    = Choices { date : Date, workouts : List String }


forDay : Date -> List Workout -> Choices
forDay date workouts =
    Choices { date = date, workouts = List.map .id workouts }


isFor : Date -> Choices -> Bool
isFor day (Choices { date }) =
    date == day


among : List Workout -> Choices -> List Workout
among workouts (Choices choices) =
    choices.workouts
        |> List.filterMap (\id -> workouts |> List.filter (\workout -> workout.id == id) |> List.head)


encode : Choices -> Value
encode (Choices { date, workouts }) =
    Encode.object
        [ ( "date", Encode.string (Date.toIsoString date) )
        , ( "workouts", Encode.list Encode.string workouts )
        ]


decoder : Decoder Choices
decoder =
    Decode.map2 (\date workouts -> Choices { date = date, workouts = workouts })
        (Decode.field "date" dateDecoder)
        (Decode.field "workouts" (Decode.list Decode.string))


dateDecoder : Decoder Date
dateDecoder =
    Decode.string
        |> Decode.andThen
            (\text ->
                case Date.fromIsoString text of
                    Ok date ->
                        Decode.succeed date

                    Err error ->
                        Decode.fail error
            )
