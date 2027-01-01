module Workouts.WarmedUpTest exposing (suite)

import ById
import Exercises.Library as Exercises
import Expect
import Fuzz
import Fuzzers
import Id exposing (WorkoutId)
import Library.Collection as Collection
import NonEmpty
import Samples exposing (cindy, heavyFives)
import Test exposing (Test)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Filter as Filter exposing (Filter, Time(..))
import Workouts.Library as Library
import Workouts.Remix as Remix exposing (Outcome(..))
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)


suite : Test
suite =
    Test.describe "Workouts.WarmedUp"
        [ Test.fuzz3 Fuzz.int Fuzzers.filter (Fuzz.pair Fuzzers.workout Fuzzers.blocks) "a workout that fits still does with its warm-up, and is found again" <|
            \number filter ( workout, blocks ) ->
                let
                    warmed : Workout
                    warmed =
                        WarmedUp.add number { filter = filter, blocks = List.filter (\block -> block.kind == WarmUp && Filter.fits filter block) blocks } workout
                in
                if not (Filter.matches filter workout) || warmed == workout then
                    Expect.equal workout.id (WarmedUp.idWithout warmed.id)

                else
                    Expect.all
                        [ \_ ->
                            if List.any (.kind >> (==) (Main Strength)) (NonEmpty.toList workout.blocks) then
                                Expect.pass

                            else
                                Filter.matches filter warmed |> Expect.equal True
                        , \_ -> WarmedUp.find { findWorkout = \id -> ById.find id [ workout ], findBlock = \id -> ById.find id blocks } warmed.id |> Expect.equal (Just warmed)
                        , \_ -> Workout.arrange (NonEmpty.toList warmed.blocks) |> Expect.ok
                        ]
                        ()
        , Test.test "one that is paired comes before the others, and none when there is no time" <|
            \() ->
                [ [], [ UpTo 24 ], [ UpTo 23 ] ]
                    |> List.map (\times -> WarmedUp.add 0 { filter = { init | times = times }, blocks = [ { general | id = Id.fromString "short" }, forCindy ] } cindy |> .id |> Id.toString)
                    |> Expect.equal [ "for-cindy_cindy", "short_cindy", "cindy" ]
        , Test.test "before strength it comes on top of the time, the shortest first" <|
            \() ->
                let
                    explained : Workout -> ( String, Maybe String )
                    explained deadlifts =
                        let
                            minutes : Int
                            minutes =
                                (Workout.totalSeconds (NonEmpty.toList deadlifts.blocks) + 59) // 60

                            filter : Filter
                            filter =
                                { init | times = [ UpTo minutes ] }

                            warmed : Workout
                            warmed =
                                WarmedUp.add 3 { filter = filter, blocks = [ { forCindy | pairings = [] }, general ] } deadlifts
                        in
                        ( Id.toString warmed.id, WarmedUp.explainTime { filter = filter, isChanged = False } warmed |> Maybe.map (String.left 33) )
                in
                findComposed (Id.fromString "_heavy-deadlifts")
                    |> Maybe.map explained
                    |> Expect.equal (Just ( "squat-and-climb__heavy-deadlifts", Just "The warm-up comes on top of your " ))
        , Test.test "says nothing of a warm-up that the filter leaves out" <|
            \() ->
                [ [], [ WarmUp ] ]
                    |> List.map (\leftOut -> WarmedUp.explainTime { filter = { init | times = [ UpTo 30 ], kindsLeftOut = leftOut }, isChanged = False } cindy |> (/=) Nothing)
                    |> Expect.equal [ True, False ]
        , Test.test "another one takes the place of the one that Coach put in it, also in a composed workout, until you had them all" <|
            \() ->
                let
                    shelf : WarmedUp.Shelf
                    shelf =
                        { filter = init, blocks = List.filter (\{ kind, pairings } -> kind == WarmUp && List.isEmpty pairings) Library.blocks }

                    another : Workout -> Maybe Workout
                    another =
                        WarmedUp.withAnother findComposed shelf

                    next : Maybe Workout -> Maybe Workout
                    next =
                        Maybe.andThen another

                    start : Maybe Workout
                    start =
                        findComposed (Id.fromString "_squat-and-climb_burpee-engine")

                    warmUps : List (Maybe String)
                    warmUps =
                        List.range 1 (List.length shelf.blocks)
                            |> List.map (\count -> List.foldl (\_ -> next) start (List.range 1 count) |> Maybe.map (.blocks >> Tuple.first >> .id >> Id.toString))
                in
                Expect.all
                    [ \_ -> List.sortBy (Maybe.withDefault "") warmUps |> Expect.equal (List.map (.id >> Id.toString >> Just) shelf.blocks |> List.sortBy (Maybe.withDefault ""))
                    , \_ -> List.drop (List.length warmUps - 1) warmUps |> Expect.equal [ Just "squat-and-climb" ]
                    , \_ -> next start |> Maybe.andThen (removeFirst findComposed) |> Expect.equal (Just (BackTo { original = Id.fromString "_squat-and-climb_burpee-engine!squat-and-climb!" }))
                    , \_ -> another heavyFives |> Expect.equal Nothing
                    ]
                    ()
        , Test.test "removing it leads back to the workout" <|
            \() ->
                WarmedUp.add 0 { filter = init, blocks = [ general ] } cindy
                    |> removeFirst (always (Just cindy))
                    |> Expect.equal (Just (BackTo { original = Id.fromString "cindy" }))
        , Test.test "removing it from your own remix leads back to that remix" <|
            \() ->
                let
                    mine : Workout
                    mine =
                        { cindy | id = Id.fromString "own-1", name = "Cindy with push-ups slowly", remix = Just { original = Workout.original cindy, changes = [ ( 0, ( Exercises.pushUp, Scale "slowly" ) ) ] } }
                in
                WarmedUp.add 0 { filter = init, blocks = [ general ] } mine
                    |> removeFirst (always (Just cindy))
                    |> Expect.equal (Just (Saved mine))
        , Test.test "removing it from a composed workout leads to that workout without it" <|
            \() ->
                findComposed (Id.fromString "_squat-and-climb_burpee-engine")
                    |> Maybe.andThen (removeFirst findComposed)
                    |> Expect.equal (Just (BackTo { original = Id.fromString "_squat-and-climb_burpee-engine!squat-and-climb!" }))
        , Test.test "it does not come back when you chose the blocks" <|
            \() ->
                case removeFirst (always (Just heavyFives)) heavyFives of
                    Just (Saved remix) ->
                        WarmedUp.add 0 { filter = init, blocks = [ general ] } remix |> Expect.equal remix

                    _ ->
                        Expect.fail "Removing a block of its own should make a remix."
        ]


findComposed : WorkoutId -> Maybe Workout
findComposed id =
    Collection.findWorkout id { equipment = [], exercises = Exercises.all, blocks = Library.blocks, workouts = [], retired = { equipment = [], exercises = [], blocks = [], workouts = [] } }


removeFirst : (WorkoutId -> Maybe Workout) -> Workout -> Maybe Outcome
removeFirst findWorkout workout =
    Remix.removeBlock 0 workout |> Maybe.map (\edit -> Remix.apply { newId = Id.fromString "own-2", findWorkout = findWorkout } edit workout)


init : Filter
init =
    Filter.init


general : Block
general =
    Library.blocks |> ById.find (Id.fromString "squat-and-climb") |> Maybe.withDefault (NonEmpty.last heavyFives.blocks)


forCindy : Block
forCindy =
    Library.blocks
        |> ById.find (Id.fromString "jacks-and-squats")
        |> Maybe.map (\block -> { block | id = Id.fromString "for-cindy", pairings = List.map .id (NonEmpty.toList cindy.blocks) })
        |> Maybe.withDefault general
