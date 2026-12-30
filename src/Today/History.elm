module Today.History exposing (Day, Entry, History, before, decoder, doneOn, encode, finish, isDoneOn, none, on, recommend, shownOn)

{-| It keeps the names of the workouts, so that one that is gone can still be shown, and the main blocks of what Today showed as they were:
steering goes by them, and a remix that you change or delete may not change the workout of the day.
-}

import Date exposing (Date)
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Id exposing (WorkoutId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Named exposing (Named)
import Today.DateJson as DateJson
import Workouts.Block exposing (Block)
import Workouts.Json
import Workouts.Results as Results
import Workouts.Workout as Workout exposing (Workout)


{-| The newest day comes first.
-}
type History
    = History (List SavedDay)


type alias SavedDay =
    { date : Date
    , recommended : Maybe (Named Id.Workout)
    , shownBlocks : List Value
    , done : List (Named Id.Workout)
    }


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
                { day | recommended = Just (Named.from workout), shownBlocks = List.map Workouts.Json.encodeBlock (Workout.mainBlocks workout) }
        )


finish : Date -> Workout -> History -> History
finish date workout =
    changeDay date
        (\day ->
            if isIn day.done workout then
                day

            else
                { day | done = day.done ++ [ Named.from workout ] }
        )


isIn : List (Named Id.Workout) -> { workout | id : WorkoutId } -> Bool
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
            List.head sameDay |> Maybe.withDefault { date = date, recommended = Nothing, shownBlocks = [], done = [] }
    in
    History (later ++ change day :: earlier)


on : Date -> History -> List Entry
on date (History days) =
    days |> List.filter (\day -> day.date == date) |> List.concatMap entries


doneOn : Date -> History -> List Entry
doneOn date =
    on date >> List.filter .isDone


isDoneOn : Date -> History -> { workout | id : WorkoutId } -> Bool
isDoneOn date history { id } =
    doneOn date history |> List.any (\entry -> entry.id == id)


{-| The main blocks of the workout that Today showed. None for a day that was saved without them.
-}
shownOn : Date -> List Exercise -> History -> List Block
shownOn date exercises (History days) =
    days
        |> List.filter (\day -> day.date == date)
        |> List.concatMap .shownBlocks
        |> List.filterMap (Decode.decodeValue (Results.blockDecoder exercises) >> Result.toMaybe)


before : Date -> History -> List Day
before date (History days) =
    days
        |> List.filter (\day -> Date.compare day.date date == LT)
        |> List.map (\day -> { date = day.date, workouts = entries day })


entries : SavedDay -> List Entry
entries { recommended, done } =
    let
        toEntry : Bool -> Named Id.Workout -> Entry
        toEntry isDone { id, name } =
            { id = id, name = name, isDone = isDone }

        notDone : List (Named Id.Workout)
        notDone =
            recommended |> Maybe.map List.singleton |> Maybe.withDefault [] |> List.filter (isIn done >> not)
    in
    List.map (toEntry False) notDone ++ List.map (toEntry True) done


encode : History -> Value
encode (History days) =
    Encode.list
        (\{ date, recommended, shownBlocks, done } ->
            Encode.object
                [ ( "date", DateJson.encode date )
                , ( "recommended", Exercises.Json.encodeMaybe Exercises.Json.encodeNamed recommended )
                , ( "shownBlocks", Encode.list identity shownBlocks )
                , ( "done", Encode.list Exercises.Json.encodeNamed done )
                ]
        )
        days


decoder : Decoder History
decoder =
    Decode.map4 SavedDay
        (Decode.field "date" DateJson.decoder)
        (Decode.field "recommended" (Decode.nullable Exercises.Json.namedDecoder))
        (Exercises.Json.fieldOr [] "shownBlocks" (Decode.list Decode.value))
        (Decode.field "done" (Decode.list Exercises.Json.namedDecoder))
        |> Decode.list
        |> Decode.map History
