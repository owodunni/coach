module Today.Choices exposing (Choices, among, decoder, encode, forDay, isFor)

{-| What today's workout is picked and composed from. It is chosen once a day, so that what you make
or download does not change today's.
-}

import ById
import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection exposing (Collection)
import Today.DateJson as DateJson


type Choices
    = Choices { date : Date, workouts : List String, blocks : List String }


forDay : Date -> Collection -> Choices
forDay date { workouts, blocks } =
    Choices { date = date, workouts = List.map .id workouts, blocks = List.map .id blocks }


isFor : Date -> Choices -> Bool
isFor day (Choices { date }) =
    date == day


{-| Also what was retired later in the day.
-}
among : Collection -> Choices -> Collection
among collection (Choices { workouts, blocks }) =
    { collection
        | workouts = List.filterMap (\id -> ById.find id (Collection.known collection).workouts) workouts
        , blocks = List.filterMap (\id -> ById.find id (Collection.known collection).blocks) blocks
    }


encode : Choices -> Value
encode (Choices { date, workouts, blocks }) =
    Encode.object
        [ ( "date", DateJson.encode date )
        , ( "workouts", Encode.list Encode.string workouts )
        , ( "blocks", Encode.list Encode.string blocks )
        ]


decoder : Decoder Choices
decoder =
    Decode.map3 (\date workouts blocks -> Choices { date = date, workouts = workouts, blocks = blocks })
        (Decode.field "date" DateJson.decoder)
        (Decode.field "workouts" (Decode.list Decode.string))
        (Decode.field "blocks" (Decode.list Decode.string))
