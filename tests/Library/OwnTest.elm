module Library.OwnTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise, Skill(..))
import Exercises.Library as Exercises
import Exercises.Source as Source exposing (Source)
import Exercises.Video as Video
import Exercises.Zones as Zones exposing (Zone(..))
import Expect
import Fuzz
import Fuzzers
import Json.Decode as Decode
import Json.Encode as Encode
import Library.Collection as Collection exposing (Items)
import Library.Own as Own exposing (Own)
import NonEmpty
import Set as SetOf
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Composer as Composer
import Workouts.Library
import Workouts.Set as Set exposing (Target(..))
import Workouts.Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Library.Own"
        [ Test.fuzz (Fuzzers.workoutOf (Fuzzers.block (Fuzz.oneOfValues (ownExercise :: Exercises.all)) |> Fuzz.map (\block -> { block | id = "own-2" }))) "a workout and its blocks are the same after a restart" <|
            \workout ->
                let
                    ( block, _ ) =
                        workout.blocks

                    ownWorkout : Workout
                    ownWorkout =
                        { workout | id = "own-3", blocks = ( { block | kind = Main Metcon }, [ { block | kind = Main Metcon } ] ) }
                in
                Own.none
                    |> Own.saveExercise ownExercise
                    |> Own.saveBlock { block | kind = Main Metcon }
                    |> Own.saveWorkout ownWorkout
                    |> restart
                    |> Result.map (Own.read library)
                    |> Expect.equal (Ok { equipment = [], exercises = [ ownExercise ], blocks = [ { block | kind = Main Metcon } ], workouts = [ ownWorkout ] })
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) "keeps the blocks with substitutes of a workout as your own" <|
            \block ->
                let
                    changed : String -> Block
                    changed substitute =
                        { block | id = "annie~double-under~" ++ substitute, name = substitute, kind = Main Metcon }
                in
                Own.none
                    |> Own.saveWorkout { id = "own-1", name = "Mine", blocks = ( changed "single-under", [ changed "jumping-jack" ] ), video = Nothing, sources = [], remix = Nothing }
                    |> Own.read library
                    |> Expect.all
                        [ .blocks >> List.map .name >> Expect.equal [ "jumping-jack", "single-under" ]
                        , .workouts >> List.map (.blocks >> NonEmpty.toList >> List.map .name) >> Expect.equal [ [ "single-under", "jumping-jack" ] ]
                        ]
        , Test.fuzz (Fuzz.listOfLengthBetween 1 3 (Fuzz.oneOfValues [ Scale "lighter", ScaleTo ( Reps 5, [] ), SubstituteWith 2 Exercises.singleUnder ])) "a remix of a composed workout is the same after a restart, and leaves no block behind" <|
            \changes ->
                let
                    composed : Maybe Workout
                    composed =
                        Composer.find "_annie~double-under--single-under" { exercises = Exercises.all, blocks = Workouts.Library.blocks }

                    saved : Maybe Workout
                    saved =
                        composed |> Maybe.map (\workout -> { workout | id = "own-1", remix = Just { original = { id = workout.id, name = workout.name }, changes = List.map (\change -> ( 0, ( Exercises.sitUp, change ) )) changes } })
                in
                saved
                    |> Maybe.map (\remix -> Own.none |> Own.saveWorkout remix |> restart |> Result.map (Own.read { library | blocks = Workouts.Library.blocks }))
                    |> Expect.equal (saved |> Maybe.map (\remix -> Ok { equipment = [], exercises = [], blocks = [], workouts = [ remix ] }))
        , Test.fuzz (Fuzzers.block (Fuzz.constant ownExercise)) "a block that you changed stays with its workout, and leaves no block behind" <|
            \block ->
                let
                    remix : Workout
                    remix =
                        { id = "own-2", name = "Mine", blocks = ( { block | id = "own-2-1", remixOf = Just "annie", kind = Main Metcon }, [] ), video = Nothing, sources = [], remix = Nothing }

                    own : Own
                    own =
                        Own.none |> Own.saveExercise ownExercise |> Own.saveWorkout remix
                in
                Expect.all
                    [ \() -> restart own |> Result.map (Own.read library >> (\{ blocks, workouts } -> ( blocks, workouts ))) |> Expect.equal (Ok ( [], [ remix ] ))
                    , \() -> Collection.exerciseUsers ownExercise.id { equipment = [], exercises = [], blocks = [], workouts = [ remix ], retired = library } |> Expect.equal [ "Mine" ]
                    ]
                    ()
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) "can still read a block with twice as much of the most there can be" <|
            \block ->
                Own.none
                    |> Own.saveBlock { block | prescription = { format = Amrap { seconds = 60 }, rounds = ( [ Set.reps Set.highestAmount Exercises.doubleUnder |> Set.withSubstitute 2 Exercises.singleUnder ], [] ) } }
                    |> Own.read library
                    |> .blocks
                    |> List.length
                    |> Expect.equal 1
        , Test.fuzz (Fuzz.list (Fuzz.intRange 0 5)) "an id is never given twice, also after deleting" <|
            \deletions ->
                deletions
                    |> List.foldl
                        (\deleted ( ids, own ) ->
                            ( Own.newId own :: ids
                            , own
                                |> Own.saveExercise { ownExercise | id = Own.newId own }
                                |> Own.removeExercise ("own-" ++ String.fromInt deleted)
                            )
                        )
                        ( [], Own.none )
                    |> (\( ids, own ) -> Own.newId own :: ids)
                    |> (\ids -> SetOf.size (SetOf.fromList ids) |> Expect.equal (List.length ids))
        , Test.test "saving again replaces, and deleting removes" <|
            \() ->
                Own.none
                    |> Own.saveExercise ownExercise
                    |> Own.saveExercise { ownExercise | name = "Better" }
                    |> Expect.all
                        [ Own.read library >> .exercises >> List.map .name >> Expect.equal [ "Better" ]
                        , Own.removeExercise ownExercise.id >> Own.read library >> .exercises >> Expect.equal []
                        ]
        , Test.test "keeps what this version of the app cannot read" <|
            \() ->
                Decode.decodeString Own.decoder """{"lastId":7,"exercises":[{"id":"own-7","from":"the future"}],"blocks":[],"workouts":[]}"""
                    |> Result.map
                        (\own ->
                            ( Own.read library own |> .exercises
                            , Own.newId own
                            , own |> Own.removeWorkout "own-1" |> Own.encode |> Encode.encode 0
                            )
                        )
                    |> Expect.equal (Ok ( [], "own-8", """{"lastId":7,"exercises":[{"id":"own-7","from":"the future"}],"blocks":[],"workouts":[]}""" ))
        , Test.fuzz (Fuzzers.block (Fuzz.constant ownExercise)) "knows what still uses an exercise or a block" <|
            \block ->
                { equipment = []
                , exercises = [ ownExercise ]
                , blocks = [ { block | name = "Mine" } ]
                , workouts = [ { id = "mine", name = "My workout", blocks = ( block, [] ), video = Nothing, sources = [], remix = Nothing } ]
                , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
                }
                    |> Expect.all
                        [ Collection.exerciseUsers ownExercise.id >> Expect.equal [ "Mine" ]
                        , Collection.exerciseUsers Exercises.airSquat.id >> Expect.equal [ ownExercise.name ]
                        , Collection.blockUsers block.id >> List.map .name >> Expect.equal [ "My workout" ]
                        ]
        ]


library : Items
library =
    { equipment = Equipment.all, exercises = Exercises.all, blocks = [], workouts = [] }


restart : Own -> Result Decode.Error Own
restart =
    Own.encode >> Encode.encode 0 >> Decode.decodeString Own.decoder


ownExercise : Exercise
ownExercise =
    { id = "own-1"
    , name = "Cossack squats"
    , equipment = []
    , summary = "Side to side."
    , steps = [ "Go down on one side." ]
    , skills = [ Skill Exercises.airSquat ]
    , scalings = [ "not as low" ]
    , substitutes = []
    , video = Video.fromId "MiwAOXgZ8Qs"
    , sources = [ "https://example.com/squats?a=b" ] |> List.filterMap (Source.addressFrom >> Maybe.map (Source "Why squat"))
    , zones = Just (Zones.from { main = [ Thighs ], lesser = [ Hips ] })
    }
