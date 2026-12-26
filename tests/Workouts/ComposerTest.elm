module Workouts.ComposerTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import NonEmpty
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Library as Library
import Workouts.Set as Set
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Composer"
        [ Test.fuzz3 Fuzz.int filter Fuzzers.blocks "composes only workouts that fit, and has every main block that fits by itself in one" <|
            \number chosen blocks ->
                Composer.compose number chosen (libraryWith blocks)
                    |> Expect.all
                        [ List.filter (Filter.matches chosen >> not) >> Expect.equal []
                        , \composed ->
                            blocks
                                |> List.filter (\block -> Block.isMain block && Filter.matches chosen { id = "", name = "", blocks = ( block, [] ), video = Nothing, sources = [], remix = Nothing })
                                |> List.filter (\{ id } -> not (List.member id (List.concatMap originalIds composed)))
                                |> Expect.equal []
                        ]
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "uses only pairings, apart from the warm-up and the cool-down, and no block twice" <|
            \number chosen blocks ->
                Composer.compose number chosen (libraryWith blocks)
                    |> List.map (.blocks >> NonEmpty.toList)
                    |> List.filter (\composed -> hasStranger composed || hasTwice composed)
                    |> Expect.equal []
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "finds each by its id again" <|
            \number chosen blocks ->
                let
                    composed : List Workout
                    composed =
                        Composer.compose number chosen (libraryWith blocks)
                in
                composed
                    |> List.map (\{ id } -> Composer.find id (libraryWith blocks))
                    |> Expect.equal (List.map Just composed)
        , Test.test "builds up to strength, and has the metcon last" <|
            \() ->
                Composer.compose 0 { time = Nothing, equipment = List.map .id Equipment.all, company = Solo } (libraryWith Library.blocks)
                    |> List.filter (\{ name } -> name == "Heavy deadlifts and Burpee engine")
                    |> List.head
                    |> Maybe.map (.blocks >> NonEmpty.toList >> List.map (.kind >> Block.kindName))
                    |> Expect.equal (Just [ "Warm-up", "Skill", "Strength", "Metcon" ])
        , Test.test "has a metcon as it is on some days, and with a substitute on others" <|
            \() ->
                List.range 0 2
                    |> List.concatMap (composedFrom [ annie ] [ Equipment.jumpRope.id ])
                    |> List.sort
                    |> Expect.equal [ [ "Annie" ], [ "Annie with jumping jacks" ], [ "Annie with single-unders" ] ]
        , Test.test "always has a substitute for what you lack the equipment for" <|
            \() ->
                List.range 0 2
                    |> List.concatMap (composedFrom [ annie ] [])
                    |> Expect.equal (List.repeat 3 [ "Annie with jumping jacks" ])
        , Test.test "leaves strength as it is" <|
            \() ->
                List.range 0 2
                    |> List.concatMap (composedFrom [ { annie | kind = Main Strength } ] [ Equipment.jumpRope.id ])
                    |> Expect.equal (List.repeat 3 [ "Annie" ])
        , Test.test "has the practice for the substitute instead" <|
            \() ->
                composedFrom [ practiceFor Exercises.singleUnder [ "annie" ], practiceFor Exercises.jumpingJack [], annie ] [] 0
                    |> Expect.equal [ [ "Jumping jacks", "Annie with jumping jacks" ] ]
        , Test.test "adds a warm-up paired with the main block, or else a general one, but never one paired only with another block" <|
            \() ->
                [ [ warmUp "General" 5 [], warmUp "For Annie" 5 [ "annie" ], { annie | kind = Main Strength } ]
                , [ warmUp "General" 5 [], warmUp "Too long for Annie" 25 [ "annie" ], { annie | kind = Main Strength } ]
                , [ warmUp "For Fran" 5 [ "fran" ], { annie | kind = Main Strength } ]
                ]
                    |> List.concatMap
                        (\blocks ->
                            Composer.compose 0 { time = Just (Minutes 30), equipment = [ Equipment.jumpRope.id ], company = Solo } (libraryWith blocks)
                                |> List.map (.blocks >> NonEmpty.toList >> List.map .name)
                        )
                    |> Expect.equal [ [ "For Annie", "Annie" ], [ "General", "Annie" ], [ "Annie" ] ]
        , Test.fuzz Fuzzers.workouts "goes through all of them, and starts over" <|
            \workouts ->
                workouts
                    |> List.filterMap (\{ id } -> Composer.after id workouts)
                    |> List.map .id
                    |> Expect.equal (startingWithSecond workouts)
        ]


libraryWith : List Block -> { exercises : List Exercise, blocks : List Block }
libraryWith blocks =
    { exercises = Exercises.all, blocks = blocks }


annie : Block
annie =
    { id = "annie"
    , name = "Annie"
    , kind = Main Metcon
    , company = Solo
    , prescription = { format = Amrap { seconds = 600 }, rounds = ( [ Set.reps 50 Exercises.doubleUnder, Set.reps 50 Exercises.sitUp ], [] ) }
    , goal = Nothing
    , remixOf = Nothing
    , pairings = []
    , video = Nothing
    , sources = []
    }


practiceFor : Exercise -> List String -> Block
practiceFor exercise pairings =
    { annie | id = exercise.id, name = exercise.name, kind = SkillBlock, prescription = { format = Amrap { seconds = 60 }, rounds = ( [ Set.reps 10 exercise ], [] ) }, pairings = pairings }


warmUp : String -> Int -> List String -> Block
warmUp name minutes pairings =
    { annie | id = name, name = name, kind = WarmUp, prescription = { format = Amrap { seconds = minutes * 60 }, rounds = ( [ Set.reps 10 Exercises.airSquat ], [] ) }, pairings = pairings }


composedFrom : List Block -> List String -> Int -> List (List String)
composedFrom blocks equipment day =
    Composer.compose day { time = Nothing, equipment = equipment, company = Solo } (libraryWith blocks)
        |> List.map (.blocks >> NonEmpty.toList >> List.map .name)


startingWithSecond : List Workout -> List String
startingWithSecond workouts =
    case List.map .id workouts of
        first :: second :: others ->
            second :: others ++ [ first ]

        _ ->
            []


originalIds : Workout -> List String
originalIds { blocks } =
    NonEmpty.toList blocks |> List.filterMap (.id >> String.split "~" >> List.head)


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
        (Fuzz.maybe (Fuzz.oneOfValues [ Minutes 10, Minutes 30, Minutes 60, MinutesOrMore 45 ]))
        (Fuzz.oneOfValues [ [], List.map .id Equipment.all ])
        (Fuzz.oneOfValues [ Solo, WithPartner ])
