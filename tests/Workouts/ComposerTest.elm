module Workouts.ComposerTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Workouts.Block as Block exposing (Block, Company(..), Kind(..))
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Library as Library
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Composer"
        [ Test.fuzz3 Fuzz.int filter Fuzzers.blocks "composes one workout that fits for every main block that fits" <|
            \number chosen blocks ->
                Composer.compose number chosen blocks
                    |> Expect.all
                        [ List.filter (Filter.matches chosen >> not) >> Expect.equal []
                        , List.length
                            >> Expect.equal
                                (blocks
                                    |> List.filter (\block -> Block.isMain block && block.company == chosen.company && Filter.fitsBlock chosen block)
                                    |> List.length
                                )
                        ]
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "uses only pairings, apart from the warm-up, and no block twice" <|
            \number chosen blocks ->
                Composer.compose number chosen blocks
                    |> List.map (.blocks >> NonEmpty.toList)
                    |> List.filter (\composed -> hasStranger composed || hasTwice composed)
                    |> Expect.equal []
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "finds a composed workout by its id" <|
            \number chosen blocks ->
                Composer.compose number chosen blocks
                    |> List.filter (\workout -> Composer.find workout.id blocks /= Just workout)
                    |> Expect.equal []
        , Test.test "builds up to strength, and has the metcon last" <|
            \() ->
                Composer.compose 0 { time = AnyTime, equipment = List.map .id Equipment.all, company = Solo } Library.blocks
                    |> List.filter (\{ name } -> name == "Heavy deadlifts and Burpee engine")
                    |> List.head
                    |> Maybe.map (.blocks >> NonEmpty.toList >> List.map (.kind >> Block.kindName))
                    |> Expect.equal (Just [ "Warm-up", "Skill", "Strength", "Metcon" ])
        , Test.test "does not find a workout when a block is gone" <|
            \() ->
                Composer.find "blocks_heavy-deadlifts_gone" Library.blocks
                    |> Expect.equal Nothing
        , Test.fuzz Fuzzers.workouts "goes through all of them, and starts over" <|
            \workouts ->
                workouts
                    |> List.filterMap (\{ id } -> Composer.after id workouts)
                    |> List.map .id
                    |> Expect.equal (startingWithSecond workouts)
        ]


startingWithSecond : List Workout -> List String
startingWithSecond workouts =
    case List.map .id workouts of
        first :: second :: others ->
            second :: others ++ [ first ]

        _ ->
            []


hasStranger : List Block -> Bool
hasStranger blocks =
    List.length blocks
        > 1
        && List.any (\block -> block.kind == SkillBlock && not (List.any (Block.arePaired block) (List.filter Block.isMain blocks))) blocks


hasTwice : List Block -> Bool
hasTwice blocks =
    List.any (\block -> List.length (List.filter ((==) block) blocks) > 1) blocks


filter : Fuzzer Filter
filter =
    Fuzz.map3 Filter
        (Fuzz.oneOfValues [ AnyTime, Minutes 10, Minutes 30, Minutes 60 ])
        (Fuzz.oneOfValues [ [], List.map .id Equipment.all ])
        (Fuzz.oneOfValues [ Solo, WithPartner ])
