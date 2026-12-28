module Today.History exposing (Day, Entry, History, before, decoder, encode, finish, none, on, recommend)

{-| It keeps the names of the workouts, so that one that is gone can still be shown.
-}

import Date exposing (Date)
import Exercises.Json
import Id exposing (WorkoutId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Today.DateJson as DateJson
import Workouts.Workout exposing (Workout)


{-| The newest day comes first.
-}
type History
    = History (List SavedDay)


type alias SavedDay =
    { date : Date
    , recommended : Maybe Named
    , done : List Named
    }


type alias Named =
    { id : WorkoutId, name : String }


type alias Day =
    { date : Date, workouts : List Entry }


type alias Entry =
    { id : WorkoutId, name : String, isDone : Bool }


none : History
none =
    History []


recommend : Date -> Workout -> History -> History
recommend date workout =
    changeDay date
        (\day ->
            if day.recommended |> Maybe.map (isIn day.done) |> Maybe.withDefault False then
                day

            else
                { day | recommended = Just (named workout) }
        )


finish : Date -> Workout -> History -> History
finish date workout =
    changeDay date
        (\day ->
            if isIn day.done workout then
                day

            else
                { day | done = day.done ++ [ named workout ] }
        )


named : Workout -> Named
named { id, name } =
    { id = id, name = name }


isIn : List Named -> { workout | id : WorkoutId } -> Bool
isIn workouts { id } =
    List.any (\workout -> workout.id == id) workouts


{-| The date of a phone can also go back, as when you travel.
-}
changeDay : Date -> (SavedDay -> SavedDay) -> History -> History
changeDay date change (History days) =
    let
        ( later, others ) =
            List.partition (\saved -> Date.compare saved.date date == GT) days

        ( sameDay, earlier ) =
            List.partition (\saved -> saved.date == date) others

        day : SavedDay
        day =
            List.head sameDay |> Maybe.withDefault { date = date, recommended = Nothing, done = [] }
    in
    History (later ++ change day :: earlier)


on : Date -> History -> List Entry
on date (History days) =
    days |> List.filter (\day -> day.date == date) |> List.concatMap entries


before : Date -> History -> List Day
before date (History days) =
    days
        |> List.filter (\day -> Date.compare day.date date == LT)
        |> List.map (\day -> { date = day.date, workouts = entries day })


entries : SavedDay -> List Entry
entries { recommended, done } =
    let
        toEntry : Bool -> Named -> Entry
        toEntry isDone { id, name } =
            { id = id, name = name, isDone = isDone }

        notDone : List Named
        notDone =
            recommended |> Maybe.map List.singleton |> Maybe.withDefault [] |> List.filter (isIn done >> not)
    in
    List.map (toEntry False) notDone ++ List.map (toEntry True) done


encode : History -> Value
encode (History days) =
    Encode.list
        (\{ date, recommended, done } ->
            Encode.object
                [ ( "date", DateJson.encode date )
                , ( "recommended", recommended |> Maybe.map encodeNamed |> Maybe.withDefault Encode.null )
                , ( "done", Encode.list encodeNamed done )
                ]
        )
        days


encodeNamed : Named -> Value
encodeNamed { id, name } =
    Encode.object [ ( "id", Exercises.Json.encodeId id ), ( "name", Encode.string name ) ]


decoder : Decoder History
decoder =
    Decode.map3 SavedDay
        (Decode.field "date" DateJson.decoder)
        (Decode.field "recommended" (Decode.nullable namedDecoder))
        (Decode.field "done" (Decode.list namedDecoder))
        |> Decode.list
        |> Decode.map History


namedDecoder : Decoder Named
namedDecoder =
    Decode.map2 Named (Decode.field "id" Exercises.Json.idDecoder) (Decode.field "name" Decode.string)
