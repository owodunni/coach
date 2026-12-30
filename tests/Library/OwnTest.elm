module Library.OwnTest exposing (suite)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise, Skill(..))
import Exercises.Json
import Exercises.Library as Exercises
import Exercises.Source as Source exposing (Source)
import Exercises.Video as Video
import Exercises.Zones as Zones exposing (Zone(..))
import Expect
import Fuzz
import Fuzzers
import Id
import Json.Decode as Decode
import Json.Encode as Encode
import Library.Collection as Collection exposing (Items)
import Library.Own as Own exposing (Own)
import Set as SetOf
import Test exposing (Test)
import Timer.Format exposing (Format(..))
import Workouts.Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Composer as Composer
import Workouts.Json
import Workouts.Library exposing (heavyFives)
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Set, Target(..))
import Workouts.Style exposing (Style(..))
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Library.Own"
        [ Test.fuzz (Fuzzers.workoutOf (Fuzzers.block (Fuzz.oneOfValues (ownExercise :: Exercises.all)) |> Fuzz.map (\block -> { block | id = Id.fromString "own-2" }))) "a workout and its blocks are the same after a restart" <|
            \workout ->
                let
                    block : Block
                    block =
                        Tuple.first workout.blocks |> (\first -> { first | kind = Main Metcon, style = CrossFit })

                    ownWorkout : Workout
                    ownWorkout =
                        { workout | id = Id.fromString "own-3", blocks = ( block, [ block ] ) }
                in
                savedWith { exercises = [ ownExercise ], blocks = [ block ] }
                    |> Result.map (Own.saveWorkout ownWorkout)
                    |> Result.andThen restart
                    |> Result.map (Own.read library)
                    |> Expect.equal (Ok { equipment = [], exercises = [ ownExercise ], blocks = [ block ], workouts = [ ownWorkout ] })
        , Test.fuzz (Fuzz.listOfLengthBetween 1 3 (Fuzz.oneOfValues [ Lighter, ScaleTo ( Reps 5, [] ), SubstituteWith 2 Exercises.singleUnder ])) "a remix of a composed workout is the same after a restart, and leaves no block behind" <|
            \changes ->
                let
                    composed : Maybe Workout
                    composed =
                        Composer.find (Id.fromString "_annie~double-under--single-under") { exercises = Exercises.all, blocks = Workouts.Library.blocks }

                    saved : Maybe Workout
                    saved =
                        composed |> Maybe.map (\workout -> { workout | id = Id.fromString "own-1", remix = Just { original = Workout.original workout, changes = List.map (\change -> ( 0, ( Exercises.sitUp, change ) )) changes } })
                in
                saved
                    |> Maybe.map (\remix -> Own.none |> Own.saveWorkout remix |> restart |> Result.map (Own.read bundled))
                    |> Expect.equal (saved |> Maybe.map (\remix -> Ok { equipment = [], exercises = [], blocks = [], workouts = [ remix ] }))
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.all)) "can still read a block with twice as much of the most there can be" <|
            \block ->
                savedWith { exercises = [], blocks = [ { block | prescription = { format = Amrap { seconds = 60 }, rounds = ( [ Set.reps Set.highestAmount Exercises.doubleUnder |> Set.withSubstitute 2 Exercises.singleUnder ], [] ) } } ] }
                    |> Result.map (Own.read library >> .blocks >> List.length)
                    |> Expect.equal (Ok 1)
        , Test.fuzz (Fuzz.list (Fuzz.intRange 0 5)) "an id is never given twice, also after deleting" <|
            \deletions ->
                deletions
                    |> List.foldl
                        (\deleted ( ids, own ) ->
                            ( Own.newId own :: ids
                            , own
                                |> Own.saveWorkout { heavyFives | id = Own.newId own }
                                |> Own.removeWorkout (Id.fromString ("own-" ++ String.fromInt deleted))
                            )
                        )
                        ( [], Own.none )
                    |> (\( ids, own ) -> Own.newId own :: ids)
                    |> (\ids -> SetOf.size (SetOf.fromList (List.map Id.toString ids)) |> Expect.equal (List.length ids))
        , Test.test "saving again replaces, and deleting removes" <|
            \() ->
                Own.none
                    |> Own.saveWorkout { heavyFives | id = Id.fromString "own-1" }
                    |> Own.saveWorkout { heavyFives | id = Id.fromString "own-1", name = "Better" }
                    |> Expect.all
                        [ Own.read bundled >> .workouts >> List.map .name >> Expect.equal [ "Better" ]
                        , Own.removeWorkout (Id.fromString "own-1") >> Own.read bundled >> .workouts >> Expect.equal []
                        ]
        , Test.test "keeps what this version of the app cannot read" <|
            \() ->
                Decode.decodeString Own.decoder """{"lastId":7,"exercises":[{"id":"own-7","from":"the future"}],"blocks":[],"workouts":[]}"""
                    |> Result.map
                        (\own ->
                            ( Own.read library own |> .exercises
                            , Own.newId own
                            , own |> Own.removeWorkout (Id.fromString "own-1") |> Own.encode |> Encode.encode 0
                            )
                        )
                    |> Expect.equal (Ok ( [], Id.fromString "own-8", """{"lastId":7,"exercises":[{"id":"own-7","from":"the future"}],"blocks":[],"workouts":[]}""" ))
        , Test.test "reads a remix from before it could have other blocks than its original" <|
            \() ->
                Decode.decodeString Own.decoder """{"lastId":1,"exercises":[],"blocks":[],"workouts":[{"id":"own-1","name":"Mine","blocks":["cindy"],"video":null,"sources":[],"remix":{"original":{"id":"cindy","name":"Cindy"},"changes":[]}}]}"""
                    |> Result.map (Own.read bundled >> .workouts >> List.map (Workout.original >> .blocks >> List.map .id))
                    |> Expect.equal (Ok [ [ Id.fromString "cindy" ] ])
        , Test.test "reads a remix from when it kept each smaller target once as one with the same change made now" <|
            \() ->
                let
                    burpees : Int -> Int -> List Set
                    burpees count smaller =
                        [ Set.reps count Exercises.burpee |> (\set -> { set | smallerTarget = Just (Reps smaller) }) ]

                    block : Block
                    block =
                        Block.unnamed (Main Metcon) { format = Amrap { seconds = 60 }, rounds = ( burpees 21 15, [ burpees 15 9, burpees 21 15 ] ) }
                in
                Decode.decodeString Own.decoder """{"lastId":1,"exercises":[],"blocks":[],"workouts":[{"id":"own-1","name":"Mine","blocks":[""],"video":null,"sources":[],"remix":{"original":{"id":"scheme","name":"Scheme"},"changes":[{"block":0,"exercise":"burpee","type":"smallerTarget","targets":[{"type":"reps","count":15},{"type":"reps","count":9}]}]}}]}"""
                    |> Result.map (Own.read { bundled | blocks = [ block ] } >> .workouts >> List.map Workout.changes)
                    |> Expect.equal (Ok [ [ ( 0, ( Exercises.burpee, ScaleTo ( Reps 15, [ Reps 9, Reps 15 ] ) ) ) ] ])
        , Test.fuzz (Fuzzers.block (Fuzz.constant ownExercise) |> Fuzz.filter (.prescription >> Prescription.exercises >> (/=) [])) "knows what still uses an exercise or a block" <|
            \block ->
                { equipment = []
                , exercises = [ ownExercise ]
                , blocks = [ { block | name = "Mine" } ]
                , workouts = [ { id = Id.fromString "mine", name = "My workout", blocks = ( block, [] ), video = Nothing, sources = [], remix = Nothing } ]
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


bundled : Items
bundled =
    { library | blocks = Workouts.Library.blocks }


{-| Older apps saved exercises and blocks too.
-}
savedWith : { exercises : List Exercise, blocks : List Block } -> Result Decode.Error Own
savedWith { exercises, blocks } =
    Encode.object
        [ ( "lastId", Encode.int 2 )
        , ( "exercises", Encode.list Exercises.Json.encode exercises )
        , ( "blocks", Encode.list Workouts.Json.encodeBlock blocks )
        , ( "workouts", Encode.list Encode.object [] )
        ]
        |> Decode.decodeValue Own.decoder


restart : Own -> Result Decode.Error Own
restart =
    Own.encode >> Encode.encode 0 >> Decode.decodeString Own.decoder


ownExercise : Exercise
ownExercise =
    { id = Id.fromString "own-1"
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
