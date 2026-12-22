module Backend.LibraryJsonTest exposing (suite)

import Backend.LibraryJson as LibraryJson
import Expect
import Json.Decode as Decode
import Test exposing (Test)
import Timer.Format as Format
import Workouts.Library exposing (Library)


suite : Test
suite =
    Test.describe "Backend.LibraryJson"
        [ Test.test "gives a movement its exercise" <|
            \() ->
                read { exercise = "burpee", rounds = "8" }
                    |> Result.map (.workouts >> List.map (\{ workout } -> ( workout.format, List.map (.exercise >> .name) workout.movements )))
                    |> Expect.equal (Ok [ ( Format.tabata, [ "Burpees" ] ) ])
        , Test.test "refuses a movement whose exercise is missing" <|
            \() -> read { exercise = "cartwheel", rounds = "8" } |> Expect.err
        , Test.test "refuses a workout without rounds" <|
            \() -> read { exercise = "burpee", rounds = "0" } |> Expect.err
        ]


read : { exercise : String, rounds : String } -> Result Decode.Error Library
read { exercise, rounds } =
    """
    { "exercises":
        [ { "id": "burpee", "name": "Burpees", "aliases": [], "equipment": [], "summary": "", "steps": [] } ]
    , "workouts":
        [ { "id": "test", "name": "Test", "company": "solo"
          , "format": { "type": "intervals", "rounds": ROUNDS, "workSeconds": 20, "restSeconds": 10 }
          , "movements": [ { "exercise": "EXERCISE", "dose": "Max" } ]
          }
        ]
    }
    """
        |> String.replace "ROUNDS" rounds
        |> String.replace "EXERCISE" exercise
        |> Decode.decodeString LibraryJson.decoder
