module Today.Choices exposing (Choices, among, decoder, encode, forDay, isFor)

{-| The workouts that today's is picked from, and the blocks to compose more from. They are chosen once a day,
so that what you make or download does not change what today's is.
-}

import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Today.DateJson as DateJson
import Workouts.Block exposing (Block)
import Workouts.Workout exposing (Workout)


type Choices
    = Choices { date : Date, workouts : List String, blocks : List String }


forDay : Date -> { library | workouts : List Workout, blocks : List Block } -> Choices
forDay date { workouts, blocks } =
    Choices { date = date, workouts = List.map .id workouts, blocks = List.map .id blocks }


isFor : Date -> Choices -> Bool
isFor day (Choices { date }) =
    date == day


among : { library | workouts : List Workout, blocks : List Block } -> Choices -> { library | workouts : List Workout, blocks : List Block }
among library (Choices { workouts, blocks }) =
    { library | workouts = pick workouts library.workouts, blocks = pick blocks library.blocks }


pick : List String -> List { a | id : String } -> List { a | id : String }
pick ids items =
    ids |> List.filterMap (\id -> items |> List.filter (\item -> item.id == id) |> List.head)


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
