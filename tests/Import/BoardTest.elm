module Import.BoardTest exposing (suite)

import Exercises.Exercise exposing (Exercise)
import Expect
import Fuzz
import Import.Board as Board
import Test exposing (Test)
import Timer.Format as Format exposing (Format(..))
import Workouts.Workout as Workout exposing (Company(..))


suite : Test
suite =
    Test.describe "Import.Board"
        [ Test.describe "reads the format"
            ([ ( "AMRAP 12", Amrap { seconds = 720 } )
             , ( "12-min AMRAP", Amrap { seconds = 720 } )
             , ( "As many rounds as possible in 12 minutes of:", Amrap { seconds = 720 } )
             , ( "EMOM 10", Emom { rounds = 10 } )
             , ( "Tabata", Format.tabata )
             , ( "3 rounds for time (15 min cap)", ForTime { rounds = 3, capSeconds = 900 } )
             , ( "5 RFT, cap 20", ForTime { rounds = 5, capSeconds = 1200 } )
             , ( "For time", ForTime { rounds = 1, capSeconds = 1800 } )
             , ( "For time (15:00 cap)", ForTime { rounds = 1, capSeconds = 900 } )
             , ( "4 rounds", ForTime { rounds = 4, capSeconds = 1800 } )
             ]
                |> List.map
                    (\( line, format ) ->
                        Test.test line <|
                            \() ->
                                Board.read exercises (line ++ "\n10 burpees")
                                    |> Expect.all
                                        [ .workout >> Maybe.map .format >> Expect.equal (Just format)
                                        , .unread >> Expect.equal []
                                        ]
                    )
            )
        , Test.describe "says so instead of misreading"
            ([ ( "AMRAP 90 sec\n10 burpees", [ "AMRAP 90 sec" ] )
             , ( "EMOM 90 sec x 8\n5 burpees", [ "EMOM 90 sec x 8" ] )
             , ( "AMRAP 7:30\n10 burpees", [ "AMRAP 7:30" ] )
             , ( "2025-11-06\nAMRAP 10\nburpees", [ "2025-11-06" ] )
             , ( "AMRAP 10\n10 burpees\n2-3 min rest between rounds", [ "2-3 min rest between rounds" ] )
             , ( "3 rounds\nAMRAP 5\n10 burpees", [ "AMRAP 5" ] )
             , ( "Tabata\n4 rounds\nburpees", [ "4 rounds" ] )
             , ( "AMRAP 10\n10 burpees\nEMOM 5 burpees", [ "EMOM 5 burpees" ] )
             , ( "3 rounds for time\n400 m run (cap 3 min)", [ "400 m run (cap 3 min)" ] )
             ]
                |> List.map
                    (\( board, unread ) ->
                        Test.test board <| \() -> Board.read exercises board |> .unread |> Expect.equal unread
                    )
            )
        , Test.test "reads movements by name or alias, keeping the amount" <|
            \() ->
                doses "AMRAP 10\n10 Burpees\n15 KB swings 24-20 kg\nrun 400m\n8 kettlebell-swings"
                    |> Expect.equal
                        [ ( "10", "Burpees" )
                        , ( "15, 24-20 kg", "Kettlebell swings" )
                        , ( "400m", "Run" )
                        , ( "8", "Kettlebell swings" )
                        ]
        , Test.test "takes the longest name that fits" <|
            \() ->
                doses "EMOM 5\n5 burpee box jumps"
                    |> Expect.equal [ ( "5", "Burpee box jumps" ) ]
        , Test.test "gives a rep scheme to the exercises under it" <|
            \() ->
                Board.read exercises "21-15-9\nburpees\nKB swings"
                    |> .workout
                    |> Maybe.map (\workout -> ( workout.format, List.map .dose workout.movements ))
                    |> Expect.equal (Just ( ForTime { rounds = 3, capSeconds = 1800 }, [ "21-15-9", "21-15-9" ] ))
        , Test.test "keeps a rep scheme written beside its exercise" <|
            \() ->
                doses "For time\n21-15-9 burpees"
                    |> Expect.equal [ ( "21-15-9", "Burpees" ) ]
        , Test.test "splits a workout written on one line" <|
            \() ->
                doses "For time: 100 burpees, 1 km run"
                    |> Expect.equal [ ( "100", "Burpees" ), ( "1 km", "Run" ) ]
        , Test.test "knows a partner workout" <|
            \() ->
                Board.read exercises "In pairs\nAMRAP 10\n10 burpees"
                    |> .workout
                    |> Maybe.map .company
                    |> Expect.equal (Just WithPartner)
        , Test.test "a second workout on the board is left unread" <|
            \() ->
                Board.read exercises "AMRAP 10\n10 burpees\nEMOM 5"
                    |> .unread
                    |> Expect.equal [ "EMOM 5" ]
        , Test.test "an AMRAP without a length is no workout yet" <|
            \() ->
                Board.read exercises "AMRAP\n10 burpees"
                    |> .workout
                    |> Expect.equal Nothing
        , Test.fuzz (Fuzz.list (Fuzz.oneOfValues [ "Bring water", "20 cartwheels", "10 burpees" ])) "every line is either a movement or unread" <|
            \lines ->
                let
                    reading : Board.Reading
                    reading =
                        Board.read exercises (String.join "\n" ("AMRAP 10" :: "1 burpee" :: lines))
                in
                (reading.workout |> Maybe.map (.movements >> List.length) |> Maybe.withDefault 0)
                    + List.length reading.unread
                    |> Expect.equal (1 + List.length lines)
        ]


doses : String -> List ( String, String )
doses text =
    Board.read exercises text
        |> .workout
        |> Maybe.map (.movements >> Workout.doses)
        |> Maybe.withDefault []


exercises : List Exercise
exercises =
    [ exercise "Burpees" []
    , exercise "Burpee box jumps" []
    , exercise "Kettlebell swings" [ "KB swings" ]
    , exercise "Run" []
    ]


exercise : String -> List String -> Exercise
exercise name aliases =
    { id = name, name = name, aliases = aliases, equipment = [], summary = "", steps = [] }
