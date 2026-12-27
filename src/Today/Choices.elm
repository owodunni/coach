module Today.Choices exposing (Choices, among, changed, decoder, encode, forDay, forgetChanged, isFor, showChanged)

{-| What today's workout is picked and composed from. It is chosen once a day, so that what you make
or download does not change today's. Only the workout that you changed today takes its place: it is still what you
want to do, also when it no longer fits the filter.
-}

import ById
import Date exposing (Date)
import Dict exposing (Dict)
import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection exposing (Collection)
import Today.DateJson as DateJson


type Choices
    = Choices { date : Date, workouts : List String, blocks : List String, changed : Maybe String }


forDay : Date -> Collection -> Choices
forDay date { workouts, blocks } =
    Choices { date = date, workouts = List.map .id workouts, blocks = List.map .id blocks, changed = Nothing }


changed : Choices -> Maybe String
changed (Choices choices) =
    choices.changed


showChanged : { workout : String } -> Choices -> Choices
showChanged { workout } (Choices choices) =
    Choices { choices | changed = Just workout }


forgetChanged : Choices -> Choices
forgetChanged (Choices choices) =
    Choices { choices | changed = Nothing }


isFor : Date -> Choices -> Bool
isFor day (Choices { date }) =
    date == day


{-| Also what was retired later in the day.
-}
among : Collection -> Choices -> Collection
among collection (Choices { workouts, blocks }) =
    let
        known : Collection.Items
        known =
            Collection.known collection

        findAll : List String -> List { a | id : String } -> List { a | id : String }
        findAll ids items =
            let
                byId : Dict String { a | id : String }
                byId =
                    ById.toDict items
            in
            List.filterMap (\id -> Dict.get id byId) ids
    in
    { collection | workouts = findAll workouts known.workouts, blocks = findAll blocks known.blocks }


encode : Choices -> Value
encode (Choices choices) =
    Encode.object
        [ ( "date", DateJson.encode choices.date )
        , ( "workouts", Encode.list Encode.string choices.workouts )
        , ( "blocks", Encode.list Encode.string choices.blocks )
        , ( "changed", choices.changed |> Maybe.map Encode.string |> Maybe.withDefault Encode.null )
        ]


decoder : Decoder Choices
decoder =
    Decode.map4 (\date workouts blocks shown -> Choices { date = date, workouts = workouts, blocks = blocks, changed = shown })
        (Decode.field "date" DateJson.decoder)
        (Decode.field "workouts" (Decode.list Decode.string))
        (Decode.field "blocks" (Decode.list Decode.string))
        (Exercises.Json.fieldOr Nothing "changed" (Decode.nullable Decode.string))
