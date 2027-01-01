module Workouts.ComposerTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Id exposing (BlockId, EquipmentId)
import List.Extra as List
import NonEmpty
import Preferences.Preference as Preference
import Samples
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Composer as Composer
import Workouts.Filter as Filter exposing (Filter, Time(..))
import Workouts.Library as Library
import Workouts.Set as Set
import Workouts.Style as Style
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.Composer"
        [ Test.fuzz3 Fuzz.int filter Fuzzers.blocks "composes only workouts that fit, and has every main block that fits by itself in one" <|
            \number chosen blocks ->
                Composer.compose { number = number, filter = chosen, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))
                    |> Expect.all
                        [ List.filter (Filter.matches chosen >> not) >> Expect.equal []
                        , \composed ->
                            blocks
                                |> List.filter (\block -> Block.isMain block && Filter.matches chosen { id = Id.fromString "", name = "", blocks = ( block, [] ), video = Nothing, sources = [], remix = Nothing })
                                |> List.filter (\{ id } -> not (List.member id (List.concatMap originalIds composed)))
                                |> Expect.equal []
                        ]
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "uses only pairings, apart from the warm-up and the cool-down, and no block twice" <|
            \number chosen blocks ->
                Composer.compose { number = number, filter = chosen, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))
                    |> List.map (.blocks >> NonEmpty.toList)
                    |> List.filter (\composed -> hasStranger composed || hasTwice composed)
                    |> Expect.equal []
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "another time takes no workout away" <|
            \number chosen blocks ->
                let
                    composedFor : Filter -> List Workout
                    composedFor asked =
                        Composer.compose { number = number, filter = asked, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))

                    all : List Workout
                    all =
                        composedFor chosen
                in
                Filter.perTime chosen
                    |> List.concatMap composedFor
                    |> List.filter (\workout -> not (List.member workout all))
                    |> Expect.equal []
        , Test.fuzz3 Fuzz.int filter Fuzzers.blocks "finds each by its id again" <|
            \number chosen blocks ->
                let
                    composed : List Workout
                    composed =
                        Composer.compose { number = number, filter = chosen, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))
                in
                composed
                    |> List.map (\{ id } -> Composer.find id (libraryWith blocks))
                    |> Expect.equal (List.map Just composed)
        , Test.test "builds up to strength, and has the metcon last" <|
            \() ->
                Composer.compose { number = 0, filter = { times = [], equipment = List.map .id Equipment.all, company = Solo, styles = [], kindsLeftOut = [] }, avoided = Preference.nothing } (Composer.prepare (libraryWith Library.blocks))
                    |> List.find (\{ name } -> name == "Heavy deadlifts and Burpee engine")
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
        , Test.test "leaves out a metcon that needs substitutes for more than two exercises" <|
            \() ->
                [ [ Exercises.doubleUnder, Exercises.gobletSquat ], [ Exercises.doubleUnder, Exercises.gobletSquat, Exercises.devilsPress ] ]
                    |> List.map (\exercises -> composedFrom [ { annie | prescription = Samples.amrap 600 (List.map (Set.reps 10) exercises) } ] [] 0)
                    |> Expect.equal [ [ [ "Annie with jumping jacks and air squats" ] ], [] ]
        , Test.test "leaves strength as it is" <|
            \() ->
                List.range 0 2
                    |> List.concatMap (composedFrom [ { annie | kind = Main Strength } ] [ Equipment.jumpRope.id ])
                    |> Expect.equal (List.repeat 3 [ "Annie" ])
        , Test.test "has the practice for the substitute instead" <|
            \() ->
                composedFrom [ practiceFor Exercises.singleUnder [ "Annie" ], practiceFor Exercises.jumpingJack [], annie ] [] 0
                    |> Expect.equal [ [ "Jumping jacks", "Annie with jumping jacks" ] ]
        , Test.test "adds a warm-up paired with the main block, or else a general one, but never one paired only with another block" <|
            \() ->
                [ [ warmUp "General" 5 [], warmUp "For Annie" 5 [ "Annie" ], { annie | kind = Main Strength } ]
                , [ warmUp "General" 5 [], warmUp "Too long for Annie" 15 [ "Annie" ], { annie | kind = Main Strength } ]
                , [ warmUp "For Fran" 5 [ "fran" ], { annie | kind = Main Strength } ]
                ]
                    |> List.concatMap
                        (\blocks ->
                            Composer.compose { number = 0, filter = { times = [ UpTo 20 ], equipment = [ Equipment.jumpRope.id ], company = Solo, styles = [], kindsLeftOut = [] }, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))
                                |> List.map (.blocks >> NonEmpty.toList >> List.map .name)
                        )
                    |> Expect.equal [ [ "For Annie", "Annie" ], [ "General", "Annie" ], [ "Annie" ] ]
        ]


libraryWith : List Block -> { exercises : List Exercise, blocks : List Block }
libraryWith blocks =
    { exercises = Exercises.all, blocks = blocks }


annie : Block
annie =
    Samples.block "Annie" (Main Metcon) (Samples.amrap 600 [ Set.reps 50 Exercises.doubleUnder, Set.reps 50 Exercises.sitUp ])


practiceFor : Exercise -> List String -> Block
practiceFor exercise pairings =
    { annie | id = Id.fromString exercise.name, name = exercise.name, kind = SkillBlock, prescription = { format = Amrap { seconds = 60 }, rounds = ( [ Set.reps 10 exercise ], [] ) }, pairings = List.map Id.fromString pairings }


warmUp : String -> Int -> List String -> Block
warmUp name minutes pairings =
    { annie | id = Id.fromString name, name = name, kind = WarmUp, prescription = { format = Amrap { seconds = minutes * 60 }, rounds = ( [ Set.reps 10 Exercises.airSquat ], [] ) }, pairings = List.map Id.fromString pairings }


composedFrom : List Block -> List EquipmentId -> Int -> List (List String)
composedFrom blocks equipment day =
    Composer.compose { number = day, filter = { times = [], equipment = equipment, company = Solo, styles = [], kindsLeftOut = [] }, avoided = Preference.nothing } (Composer.prepare (libraryWith blocks))
        |> List.map (.blocks >> NonEmpty.toList >> List.map .name)


originalIds : Workout -> List BlockId
originalIds { blocks } =
    NonEmpty.toList blocks |> List.filterMap (.id >> BlockId.read >> Maybe.map .block)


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
    Fuzz.map5 Filter
        (Fuzz.oneOfValues [ [], [ UpTo 10 ], [ UpTo 30 ], [ UpTo 45 ], [ HourOrMore ], [ UpTo 10, UpTo 45 ], [ UpTo 15, HourOrMore ], Filter.allTimes ])
        (Fuzz.oneOfValues [ [], List.map .id Equipment.all ])
        (Fuzz.oneOfValues Block.allCompanies)
        (Fuzz.oneOfValues [ [], [ Style.CrossFit ], [ Style.Tabata, Style.Hiit ] ])
        (Fuzz.oneOfValues [ [], [ WarmUp ], [ SkillBlock, CoolDown ] ])
