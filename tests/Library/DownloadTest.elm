module Library.DownloadTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Exercises.Library
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection exposing (Collection)
import Library.Download as Download
import Test exposing (Test)
import Workouts.Library


suite : Test
suite =
    Test.describe "Library.Download"
        [ Test.test "the library that the app comes with survives being sent" <|
            \() ->
                Download.encode { exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all }
                    |> Download.read
                    |> Expect.equal (Ok { collection = everything, problems = [] })
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.Library.all)) "any block survives being sent" <|
            \block ->
                Download.encode { exercises = Exercises.Library.all, blocks = [ block ], workouts = [] }
                    |> Download.read
                    |> Result.map (.collection >> .blocks)
                    |> Expect.equal (Ok [ block ])
        , Test.test "leaves out what it cannot read, and keeps the others" <|
            \() ->
                library
                    [ item "plank" "active" (exercise "plank" []), item "odd" "active" (Encode.string "odd") ]
                    [ item "rows" "active" (Encode.object []) ]
                    |> Download.read
                    |> Result.map (\{ collection, problems } -> ( List.map .id collection.exercises, List.map .id problems ))
                    |> Expect.equal (Ok ( [ "plank" ], [ "odd", "rows" ] ))
        , Test.test "finds a skill further down the list" <|
            \() ->
                library [ item "toes-to-bar" "active" (exercise "toes-to-bar" [ "knee-raise" ]), item "knee-raise" "active" (exercise "knee-raise" []) ] []
                    |> Download.read
                    |> Result.map .problems
                    |> Expect.equal (Ok [])
        , Test.test "leaves out exercises that need each other, or one that is missing" <|
            \() ->
                library
                    [ item "one" "active" (exercise "one" [ "other" ])
                    , item "other" "active" (exercise "other" [ "one" ])
                    , item "third" "active" (exercise "third" [ "missing" ])
                    ]
                    []
                    |> Download.read
                    |> Result.map (\{ collection, problems } -> ( List.map .id collection.exercises, List.map .id problems ))
                    |> Expect.equal (Ok ( [], [ "one", "other", "third" ] ))
        , Test.test "finds a retired exercise, but does not list it" <|
            \() ->
                library [ item "plank" "retired" (exercise "plank" []) ] []
                    |> Download.read
                    |> Result.map (.collection >> (\collection -> ( collection.exercises, Collection.findExercise "plank" collection |> Maybe.map .id )))
                    |> Expect.equal (Ok ( [], Just "plank" ))
        , Test.test "refuses a number that would keep the clock busy forever" <|
            \() ->
                Encode.encode 0 (Download.encode { exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all })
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


item : String -> String -> Value -> Value
item id status content =
    Encode.object [ ( "id", Encode.string id ), ( "status", Encode.string status ), ( "content", content ) ]


exercise : String -> List String -> Value
exercise id skills =
    Encode.object
        [ ( "id", Encode.string id )
        , ( "name", Encode.string id )
        , ( "equipment", Encode.list Encode.string [] )
        , ( "summary", Encode.string "" )
        , ( "steps", Encode.list Encode.string [] )
        , ( "skills", Encode.list Encode.string skills )
        , ( "scalings", Encode.list Encode.string [] )
        , ( "substitutes", Encode.list Encode.string [] )
        ]
