module Workouts.LibraryTest exposing (suite)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Test exposing (Test)
import Workouts.Library as Library
import Workouts.Part exposing (Kind(..), Part)
import Workouts.Workout as Workout


suite : Test
suite =
    Test.describe "Workouts.Library"
        [ Test.test "finds every workout by its own id" <|
            \() ->
                Library.all
                    |> List.filterMap (.id >> Library.find)
                    |> Expect.equal Library.all
        , Test.test "every part has something to do, that can be looked up" <|
            \() ->
                Library.all
                    |> List.concatMap Workout.allParts
                    |> List.filter
                        (\{ movements } ->
                            List.isEmpty movements
                                || List.any (\{ exercise } -> Exercises.find exercise.id /= Just exercise) movements
                        )
                    |> Expect.equal []
        , Test.test "a warm-up comes first" <|
            \() ->
                Library.all
                    |> List.filter (.parts >> Tuple.second >> List.any (\part -> part.kind == WarmUp))
                    |> Expect.equal []
        , Test.test "a skill part prepares for an exercise that comes later" <|
            \() ->
                Library.all
                    |> List.concatMap (Workout.allParts >> skillsNothingNeeds)
                    |> Expect.equal []
        ]


skillsNothingNeeds : List Part -> List Exercise
skillsNothingNeeds =
    List.foldr
        (\part { needed, unneeded } ->
            let
                exercises : List Exercise
                exercises =
                    List.map .exercise part.movements
            in
            { needed = List.concatMap Exercise.skills exercises ++ needed
            , unneeded =
                if part.kind == Skill then
                    List.filter (\exercise -> not (List.member exercise needed)) exercises ++ unneeded

                else
                    unneeded
            }
        )
        { needed = [], unneeded = [] }
        >> .unneeded
