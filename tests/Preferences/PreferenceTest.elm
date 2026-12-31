module Preferences.PreferenceTest exposing (suite)

import Exercises.Library as Exercises
import Expect
import Fuzz
import Id
import Json.Decode as Decode
import Json.Encode as Encode
import Preferences.Explanation as Explanation
import Preferences.Preference as Preference exposing (Preference(..), Preferences, Subject)
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Preferences.Preference"
        [ Test.fuzz (Fuzz.list (Fuzz.pair (Fuzz.oneOfValues subjects) (Fuzz.oneOfValues [ Favourite, Avoided ]))) "each exercise, block and workout is the same after a restart" <|
            \toggled ->
                let
                    preferences : Preferences
                    preferences =
                        List.foldl (\( subject, preference ) -> Preference.toggle subject preference) Preference.none toggled
                in
                Encode.encode 0 (Preference.encode preferences)
                    |> Decode.decodeString Preference.decoder
                    |> Result.map (\saved -> List.map (\subject -> Preference.chosenFor subject saved) subjects)
                    |> Expect.equal (Ok (List.map (\subject -> Preference.chosenFor subject preferences) subjects))
        , Test.test "reads what was saved before blocks and workouts, and what a later app may add" <|
            \() ->
                """{"favourites":[{"id":"run"}],"avoided":[{"id":"run","because":["shoulder"]}]}"""
                    |> Decode.decodeString Preference.decoder
                    |> Result.map (Preference.chosenFor (Preference.forExercise Exercises.run.id))
                    |> Expect.equal (Ok (Just Avoided))
        , Test.test "a favourite cannot be avoided or deleted, what you avoid can only be deleted, and a composed workout is never avoided" <|
            \() ->
                let
                    after : List Preference -> String -> { chosen : Maybe Preference, canDelete : Bool }
                    after presses id =
                        let
                            subject : Subject
                            subject =
                                Preference.forWorkout (Id.fromString id)

                            preferences : Preferences
                            preferences =
                                List.foldl (Preference.toggle subject) Preference.none presses
                        in
                        { chosen = Preference.chosenFor subject preferences, canDelete = Preference.whyNotDelete subject preferences == Nothing }
                in
                [ after [ Favourite, Avoided ] "own-1", after [ Avoided, Favourite ] "own-1", after [ Avoided ] "_warm-up_cindy~run--row" ]
                    |> Expect.equal
                        [ { chosen = Just Favourite, canDelete = False }
                        , { chosen = Just Avoided, canDelete = True }
                        , { chosen = Nothing, canDelete = True }
                        ]
        , Test.test "what a later app explains is not in the way of what you have seen" <|
            \() ->
                Decode.decodeString Explanation.decoder """["explain-block","explain-later"]"""
                    |> Result.map (\seen -> List.filter (\explanation -> Explanation.isSeen explanation seen) Explanation.all)
                    |> Expect.equal (Ok [ Explanation.OfBlock ])
        , Test.test "a workout keeps its star with what Coach changed in it, and a block with a substitute" <|
            \() ->
                let
                    workout : String -> Subject
                    workout =
                        Id.fromString >> Preference.forWorkout
                in
                Expect.all
                    [ \_ -> List.map workout [ "warm-up_cindy", "cindy~0--run--jumping-jack!old!new", "warm-up_cindy!old!" ] |> Expect.equal (List.repeat 3 (workout "cindy"))
                    , \_ -> Preference.forBlock (Id.fromString "fran~pull-up--ring-row") |> Expect.equal (Preference.forBlock (Id.fromString "fran"))
                    , \_ -> List.map workout [ "warm-up__annie~double-under--run_stretch", "_annie~double-under--run_stretch~0--sit-up--v-up!stretch!walk" ] |> Expect.equal (List.repeat 2 (workout "_annie~double-under--run_stretch"))
                    ]
                    ()
        ]


subjects : List Subject
subjects =
    [ "run", "cindy" ]
        |> List.concatMap
            (\id ->
                Preference.forExercise (Id.fromString id)
                    :: Preference.forBlock (Id.fromString id)
                    :: List.map (Id.fromString >> Preference.forWorkout) [ id, "_warm-up_" ++ id ++ "~run--row" ]
            )
