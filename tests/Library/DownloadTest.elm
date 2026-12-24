module Library.DownloadTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Exercises.Library
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection exposing (Collection, Items)
import Library.Download as Download
import Test exposing (Test)
import Workouts.Json
import Workouts.Library


suite : Test
suite =
    Test.describe "Library.Download"
        [ Test.test "the library that the app comes with survives being sent" <|
            \() ->
                sent { exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all }
                    |> Download.read
                    |> Expect.equal (Ok { collection = everything, problems = [] })
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.Library.all)) "any block survives being sent" <|
            \block ->
                sent { exercises = Exercises.Library.all, blocks = [ block ], workouts = [] }
                    |> Download.read
                    |> Result.map (.collection >> .blocks)
                    |> Expect.equal (Ok [ block ])
        , Test.test "leaves out what it cannot read, and keeps the others" <|
            \() ->
                library
                    [ item "plank" False (exercise "plank" []), item "odd" False [ ( "name", Encode.string "Odd" ) ] ]
                    [ item "rows" False [] ]
                    |> Download.read
                    |> Result.map (\{ collection, problems } -> ( List.map .id collection.exercises, List.map .id problems ))
                    |> Expect.equal (Ok ( [ "plank" ], [ "odd", "rows" ] ))
        , Test.test "finds a skill further down the list" <|
            \() ->
                library [ item "toes-to-bar" False (exercise "toes-to-bar" [ "knee-raise" ]), item "knee-raise" False (exercise "knee-raise" []) ] []
                    |> Download.read
                    |> Result.map .problems
                    |> Expect.equal (Ok [])
        , Test.test "leaves out exercises that need each other, or one that is missing" <|
            \() ->
                library
                    [ item "one" False (exercise "one" [ "other" ])
                    , item "other" False (exercise "other" [ "one" ])
                    , item "third" False (exercise "third" [ "missing" ])
                    ]
                    []
                    |> Download.read
                    |> Result.map (\{ collection, problems } -> ( List.map .id collection.exercises, List.map .id problems ))
                    |> Expect.equal (Ok ( [], [ "one", "other", "third" ] ))
        , Test.test "finds a retired exercise, but does not list it" <|
            \() ->
                library [ item "plank" True (exercise "plank" []) ] []
                    |> Download.read
                    |> Result.map (.collection >> (\collection -> ( collection.exercises, Collection.findExercise "plank" collection |> Maybe.map .id )))
                    |> Expect.equal (Ok ( [], Just "plank" ))
        , Test.test "refuses a number that would keep the clock busy forever" <|
            \() ->
                Encode.encode 0 (sent { exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all })
                    |> String.replace "\"seconds\":1200" "\"seconds\":1200000000"
                    |> Decode.decodeString Decode.value
                    |> Result.andThen Download.read
                    |> Result.map (.problems >> List.map .id >> List.member "cindy")
                    |> Expect.equal (Ok True)
        ]


everything : Collection
everything =
    { exercises = List.filter (hasSkills >> not) Exercises.Library.all ++ List.filter hasSkills Exercises.Library.all
    , blocks = Workouts.Library.blocks
    , workouts = Workouts.Library.all
    , retired = { exercises = [], blocks = [], workouts = [] }
    }


hasSkills : Exercise -> Bool
hasSkills { skills, substitutes } =
    not (List.isEmpty skills && List.isEmpty substitutes)


library : List Value -> List Value -> Value
library exercises workouts =
    Encode.object [ ( "exercises", Encode.list identity exercises ), ( "blocks", Encode.list identity [] ), ( "workouts", Encode.list identity workouts ) ]


item : String -> Bool -> List ( String, Value ) -> Value
item id isRetired content =
    Encode.object (( "id", Encode.string id ) :: ( "retired", Encode.bool isRetired ) :: content)


exercise : String -> List String -> List ( String, Value )
exercise name skills =
    [ ( "name", Encode.string name )
    , ( "equipment", Encode.list Encode.string [] )
    , ( "summary", Encode.string "" )
    , ( "steps", Encode.list Encode.string [] )
    , ( "skills", Encode.list Encode.string skills )
    , ( "scalings", Encode.list Encode.string [] )
    , ( "substitutes", Encode.list Encode.string [] )
    ]


{-| As the server sends it: its own columns are beside those of the item.
-}
sent : Items -> Value
sent { exercises, blocks, workouts } =
    Encode.object
        [ ( "exercises", Encode.list (Exercises.Json.encode >> withColumns) exercises )
        , ( "blocks", Encode.list (Workouts.Json.encodeBlock >> withColumns) blocks )
        , ( "workouts", Encode.list (Workouts.Json.encode >> withColumns) workouts )
        ]


withColumns : Value -> Value
withColumns content =
    Decode.decodeValue (Decode.keyValuePairs Decode.value) content
        |> Result.withDefault []
        |> (::) ( "retired", Encode.bool False )
        |> Encode.object
