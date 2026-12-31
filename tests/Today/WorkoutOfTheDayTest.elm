module Today.WorkoutOfTheDayTest exposing (suite)

import Date exposing (Date)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library as Exercises
import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Id exposing (BlockId, ExerciseId, Id, WorkoutId)
import Library.Collection as Collection exposing (Collection)
import NonEmpty
import Preferences.Preference as Preference exposing (Chosen)
import Samples
import Test exposing (Test)
import Time
import Today.Choices as Choices
import Today.History as History exposing (History)
import Today.LastDays as LastDays exposing (Day)
import Today.WorkoutOfTheDay as WorkoutOfTheDay exposing (Recommendations)
import Workouts.Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Library as Library
import Workouts.MadePossible as MadePossible
import Workouts.Prescription as Prescription
import Workouts.Remix as Remix
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Set as Set
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


suite : Test
suite =
    Test.describe "Today.WorkoutOfTheDay"
        [ Test.fuzz3 Fuzzers.workouts Fuzzers.favourites days "asking for another goes through every workout before repeating one" <|
            \workouts favourites date ->
                let
                    ordered : List Workout
                    ordered =
                        WorkoutOfTheDay.inOrder date [] favourites workouts
                in
                List.range 0 (List.length workouts - 1)
                    |> List.filterMap (\skipped -> WorkoutOfTheDay.choose { skipped = skipped } ordered)
                    |> idsOf
                    |> List.sort
                    |> Expect.equal (List.sort (idsOf workouts))
        , Test.test "one from the library comes twice as often as a composed one or one with a substitute, and a favourite makes that six times as often" <|
            \() ->
                let
                    daysWith : String -> String -> Favourites -> Float
                    daysWith id other favourites =
                        List.range 738001 741000
                            |> List.filterMap
                                (\day ->
                                    [ workout "run" (block "run" Exercises.run), workout other (block "snatch" Exercises.dumbbellSnatch) ]
                                        |> WorkoutOfTheDay.inOrder (Date.fromRataDie day) [] favourites
                                        |> List.head
                                )
                            |> List.filter (.id >> Id.toString >> (==) id)
                            |> List.length
                            |> toFloat
                in
                Expect.all
                    [ \() -> daysWith "run" "_snatch" Favourites.none |> Expect.within (Expect.Absolute 100) 2000
                    , \() -> daysWith "run" "snatch~0--devils-press--dumbbell-snatch" Favourites.none |> Expect.within (Expect.Absolute 100) 2000
                    , \() -> daysWith "_snatch" "_snatch" (Favourites.fromIds [ Equipment.dumbbells.id ]) |> Expect.within (Expect.Absolute 100) 2250
                    ]
                    ()
        , Test.fuzz (Fuzz.intRange 1 7) "a main block of the last seven days comes last, done or only shown, also with a substitute" <|
            \daysAgo ->
                let
                    other : Workout
                    other =
                        workout "other" (block "other" Exercises.pullUp)

                    first : History -> Results -> Maybe String
                    first history results =
                        inOrderAfter history results [ version, other ] |> List.head
                in
                [ first (History.recommend (ago daysAgo) seen History.none) Results.none
                , first History.none (did daysAgo seen Results.none)
                ]
                    |> Expect.equal [ Just "other", Just "other" ]
        , Test.test "when all of them are from the last seven days, the longest ago comes first" <|
            \() ->
                let
                    workouts : List Workout
                    workouts =
                        [ Exercises.run, Exercises.pullUp, Exercises.airSquat ] |> List.map (\exercise -> workout exercise.name (block exercise.name exercise))
                in
                inOrderAfter History.none (List.map2 did [ 2, 5, 1 ] workouts |> List.foldl (<|) Results.none) workouts
                    |> Expect.equal [ "Pull-ups", "Run", "Air squats" ]
        , Test.fuzz (Fuzz.intRange 2 7) "one that trains what yesterday's did comes after another of the last seven days" <|
            \daysAgo ->
                let
                    pullUps : String -> Workout
                    pullUps name =
                        workout name (block name Exercises.pullUp)

                    runs : Workout
                    runs =
                        workout "runs" (block "runs" Exercises.run)
                in
                inOrderAfter History.none (Results.none |> did daysAgo runs |> did 1 (pullUps "yesterday")) [ pullUps "new", runs ]
                    |> Expect.equal [ "runs", "new" ]
        , Test.test "a workout that you stopped at once and still ended counts as yesterday's" <|
            \() ->
                let
                    stopped : Results
                    stopped =
                        Results.save (ago 1)
                            { startedAt = Time.millisToPosix 1
                            , workout = seen
                            , result = { attempt = Samples.attempt (Tuple.first seen.blocks), score = StoppedEarly { seconds = 60, rounds = 0 } }
                            , splits = []
                            }
                            Results.none
                in
                inOrderAfter (History.finish (ago 1) seen History.none) stopped [ version, workout "other" (block "other" Exercises.run) ]
                    |> Expect.equal [ "other", "version" ]
        , Test.test "a remix that Today showed yesterday still counts when it is gone" <|
            \() ->
                inOrderAfter (History.recommend (ago 1) (workout "gone" (block "cindy" Exercises.pullUp)) History.none) Results.none [ version, workout "other" (block "other" Exercises.run) ]
                    |> Expect.equal [ "other", "version" ]
        , Test.fuzz2 (Fuzz.intRange 1 6) days "no remix comes right after another of the same workout, when others can go between" <|
            \count date ->
                let
                    named : String -> (Int -> String) -> List Workout
                    named name toBlock =
                        List.range 1 count |> List.map (\number -> workout (name ++ String.fromInt number) (block (toBlock number) Exercises.pullUp))
                in
                WorkoutOfTheDay.inOrder date [] Favourites.none (named "remix" (always "cindy") ++ named "other" String.fromInt)
                    |> List.take count
                    |> List.map (.name >> String.startsWith "remix")
                    |> (\areRemixes -> List.map2 (&&) areRemixes (List.drop 1 areRemixes))
                    |> List.member True
                    |> Expect.equal False
        , Test.fuzz3 days Fuzzers.filter avoiding "needs nothing that you lack, has nothing that you avoid, and finds each workout by its id again" <|
            \date filter avoided ->
                let
                    isPossible : Workout -> Bool
                    isPossible =
                        Workout.prescriptions >> List.all (Prescription.isPossible { equipment = filter.equipment, avoided = avoided.exercises })

                    isAvoided : Workout -> Bool
                    isAvoided found =
                        hasAvoidedBlock avoided found || List.member (WorkoutId.asSaved found.id) avoided.workouts
                in
                WorkoutOfTheDay.fittingWithComposed date { filter = filter, avoided = avoided } (WorkoutOfTheDay.prepare collection)
                    |> List.filter (\found -> isAvoided found || not (isPossible found) || Collection.findWorkout found.id collection /= Just found)
                    |> Expect.equal []
        , Test.fuzz2 (Fuzz.oneOfValues starredComposed) days "a composed workout with a star comes every day, once, and still has its star when Coach changes it or you exchange its warm-up" <|
            \starred date ->
                WorkoutOfTheDay.fittingWithComposed date { filter = Filter.init, avoided = { nothing | blocks = List.map Id.fromString [ "walk", "squat-and-climb" ] } } (WorkoutOfTheDay.prepare (Collection.withComposed [ starred ] unstarred))
                    |> List.filter (\found -> WorkoutId.asSaved found.id == starred || besidesWarmUp found == (Collection.findWorkout starred collection |> Maybe.map besidesWarmUp |> Maybe.withDefault []))
                    |> List.map (\found -> ( WorkoutId.asSaved found.id, exchangeWarmUp found |> Maybe.map (\other -> ( WorkoutId.asSaved other.id, Collection.findWorkout other.id collection == Just other )) ))
                    |> Expect.equal [ ( starred, Just ( starred, True ) ) ]
        , Test.test "one that the library has too does not come twice" <|
            \() ->
                let
                    metcon : Workout
                    metcon =
                        workout "metcon" (block "burpees" Exercises.burpee)

                    composed : Workout
                    composed =
                        { metcon | id = Id.fromString "_burpees" }

                    comesFrom : List Workout -> List String
                    comesFrom workouts =
                        { exercises = Exercises.all, blocks = NonEmpty.toList metcon.blocks, workouts = workouts }
                            |> WorkoutOfTheDay.prepare
                            |> WorkoutOfTheDay.fittingWithComposed today { filter = Filter.init, avoided = nothing }
                            |> idsOf
                in
                [ [], [ composed ], [ metcon, composed ] ] |> List.map comesFrom |> Expect.equal [ [ "_burpees" ], [ "_burpees" ], [ "metcon" ] ]
        , Test.fuzz3 days (Fuzz.oneOfValues collection.workouts) (Fuzz.list (Fuzz.oneOfValues (List.map .id Library.blocks))) "today's workout keeps its main blocks and your changes to them when you avoid its other blocks, one after another" <|
            \date shown avoided ->
                let
                    refreshed : Chosen -> Recommendations
                    refreshed before =
                        WorkoutOfTheDay.refresh { from | date = Just date, avoided = before } WorkoutOfTheDay.notYet

                    avoidOne : BlockId -> ( Chosen, Maybe Workout ) -> ( Chosen, Maybe Workout )
                    avoidOne id ( before, still ) =
                        let
                            after : Chosen
                            after =
                                { before | blocks = id :: before.blocks }
                        in
                        ( after, Maybe.andThen (WorkoutOfTheDay.keepToday { before = before, after = after } date (refreshed before)) still )

                    sidesOnly : List BlockId
                    sidesOnly =
                        List.filter (\id -> not (List.any (.id >> BlockId.withoutSubstitutes >> (==) id) (Workout.mainBlocks shown))) avoided

                    ( all, kept ) =
                        List.foldl avoidOne ( Preference.nothing, Just shown ) sidesOnly
                in
                case kept of
                    Just found ->
                        Expect.all
                            [ \_ -> Workout.mainBlocks found |> Expect.equal (Workout.mainBlocks shown)
                            , \_ -> hasAvoidedBlock all found |> Expect.equal False
                            , \_ -> Collection.findWorkout found.id collection |> Expect.equal (Just found)
                            , \_ -> Workout.arrange (NonEmpty.toList found.blocks) |> Expect.ok
                            ]
                            ()

                    Nothing ->
                        Expect.fail "It should stay."
        , Test.test "a warm-up, a cool-down and practice that you avoid give way to others, or to nothing, and a main block takes the workout away" <|
            \() ->
                let
                    without : List String -> List (List String)
                    without avoided =
                        { exercises = Exercises.all, blocks = [ warmUp "row", side "walk" CoolDown, side "stretch" CoolDown, practice "hang", practice "swing", metcon ], workouts = [ full ] }
                            |> WorkoutOfTheDay.prepare
                            |> WorkoutOfTheDay.fittingWithComposed today { filter = Filter.init, avoided = { nothing | blocks = List.map Id.fromString avoided } }
                            |> List.filter (.id >> WorkoutId.asSaved >> (==) full.id)
                            |> List.map (.blocks >> NonEmpty.toList >> List.map .name)

                    metcon : Block
                    metcon =
                        block "metcon" Exercises.burpee

                    side : String -> Kind -> Block
                    side name kind =
                        Samples.block name kind (Samples.amrap 60 [ Set.reps 10 Exercises.airSquat ])

                    warmUp : String -> Block
                    warmUp name =
                        side name WarmUp

                    practice : String -> Block
                    practice name =
                        let
                            unpaired : Block
                            unpaired =
                                side name SkillBlock
                        in
                        { unpaired | pairings = [ metcon.id ] }

                    full : Workout
                    full =
                        Samples.workout "full" ( warmUp "jog", [ practice "hang", metcon, side "walk" CoolDown ] )
                in
                [ [], [ "jog", "hang", "walk" ], [ "jog", "row", "hang", "swing", "walk", "stretch" ], [ "metcon" ] ]
                    |> List.map without
                    |> Expect.equal [ [ [ "jog", "hang", "metcon", "walk" ] ], [ [ "row", "swing", "metcon", "stretch" ] ], [ [ "metcon" ] ], [] ]
        , Test.test "no cool-down brings a third substitute, in a workout from the library or a composed one" <|
            \() ->
                let
                    init : Filter
                    init =
                        Filter.init

                    coolDownsWith : List Exercise -> List Workout -> List (List String)
                    coolDownsWith exercises workouts =
                        { exercises = Exercises.all, blocks = [ metconOf exercises, Samples.block "hang" CoolDown (Samples.amrap 60 [ Set.reps 10 Exercises.toesToBar ]) ], workouts = workouts }
                            |> WorkoutOfTheDay.prepare
                            |> WorkoutOfTheDay.fittingWithComposed today { filter = { init | equipment = [ Equipment.pullUpBar.id ] }, avoided = { nothing | exercises = [ Exercises.toesToBar.id ], blocks = [ Id.fromString "walk" ] } }
                            |> List.map (.blocks >> NonEmpty.toList >> List.filter (.kind >> (==) CoolDown) >> List.map (.id >> BlockId.withoutSubstitutes >> Id.toString))

                    metconOf : List Exercise -> Block
                    metconOf exercises =
                        Samples.block "metcon" (Main Metcon) (Samples.amrap 600 (List.map (Set.reps 10) exercises))

                    bothWith : List Exercise -> List (List (List String))
                    bothWith exercises =
                        List.map (coolDownsWith exercises) [ [], [ Samples.workout "full" ( metconOf exercises, [ coolDown "walk" ] ) ] ]
                in
                [ [ Exercises.doubleUnder ], [ Exercises.doubleUnder, Exercises.gobletSquat ] ]
                    |> List.map bothWith
                    |> Expect.equal [ [ [ [ "hang" ] ], [ [ "hang" ] ] ], [ [ [] ], [ [] ] ] ]
        , Test.test "an avoided exercise gets a substitute in a metcon, and takes strength away" <|
            \() ->
                let
                    doubleUnders : String -> Kind -> Workout
                    doubleUnders name kind =
                        Samples.workout name ( Samples.block name kind (Samples.amrap 600 [ Set.reps 10 Exercises.doubleUnder ]), [] )
                in
                { exercises = Exercises.all, blocks = [], workouts = [ doubleUnders "metcon" (Main Metcon), doubleUnders "strength" (Main Strength) ] }
                    |> WorkoutOfTheDay.prepare
                    |> WorkoutOfTheDay.fittingWithComposed today { filter = Filter.init, avoided = { nothing | exercises = [ Exercises.doubleUnder.id ] } }
                    |> List.map .name
                    |> Expect.equal [ "metcon with jumping jacks" ]
        , Test.test "the same workout does not come from the library with a substitute, and composed with the same one" <|
            \() ->
                let
                    metcon : Block
                    metcon =
                        block "metcon" Exercises.toesToBar

                    fitting : List Workout
                    fitting =
                        { exercises = Exercises.all, blocks = [ metcon, coolDown "walk" ], workouts = [ workout "metcon" metcon ] }
                            |> WorkoutOfTheDay.prepare
                            |> WorkoutOfTheDay.fittingWithComposed today { filter = Filter.init, avoided = nothing }
                in
                List.map .name fitting |> Expect.equal [ "metcon with sit-ups" ]
        , Test.test "today's workout changes when you avoid what it has, and when you no longer avoid what a substitute is in for, unless you changed it" <|
            \() ->
                let
                    runs : Workout
                    runs =
                        workout "runs" (block "runs" Exercises.run)

                    composed : Workout
                    composed =
                        workout "_x~run--jumping-jack" (block "x~run--jumping-jack" Exercises.jumpingJack)

                    substituted : Workout
                    substituted =
                        workout "warm-up_runs~0--run--jumping-jack" (block "runs" Exercises.jumpingJack)

                    changedByYou : Workout
                    changedByYou =
                        workout "own-1" (block "x~run--jumping-jack" Exercises.jumpingJack)

                    withAnotherWarmUp : Workout
                    withAnotherWarmUp =
                        workout "other_runs~0--run--jumping-jack" (block "runs" Exercises.jumpingJack)

                    affects : List ExerciseId -> List ExerciseId -> Workout -> Bool
                    affects before after =
                        MadePossible.isAffected { before = { nothing | exercises = before }, after = { nothing | exercises = after }, recommendations = [ runs, composed, substituted ] }
                in
                [ affects [] [ Exercises.run.id ] runs
                , affects [ Exercises.run.id ] [] composed
                , affects [ Exercises.run.id ] [] substituted
                , affects [] [ Exercises.pullUp.id ] runs
                , affects [ Exercises.run.id ] [] runs
                , affects [ Exercises.pullUp.id ] [] composed
                , affects [ Exercises.run.id ] [] changedByYou
                , affects [ Exercises.run.id ] [] withAnotherWarmUp
                , affects [] [ Exercises.jumpingJack.id ] changedByYou
                ]
                    |> Expect.equal [ True, True, True, False, False, False, False, False, True ]
        ]


{-| Composed for another day.
-}
starredComposed : List WorkoutId
starredComposed =
    WorkoutOfTheDay.fittingWithComposed (ago 9) { filter = Filter.init, avoided = nothing } (WorkoutOfTheDay.prepare unstarred)
        |> List.map .id
        |> List.filter WorkoutId.isComposed


exchangeWarmUp : Workout -> Maybe Workout
exchangeWarmUp =
    WarmedUp.withAnother (\id -> Collection.findWorkout id collection) { filter = Filter.init, blocks = Library.blocks }


collection : Collection
collection =
    Collection.withComposed starredComposed unstarred


{-| With what the library that a new install starts with does not have yet: other blocks around the main one, and a remix.
-}
unstarred : Collection
unstarred =
    let
        around : Block -> List Block -> List Workout
        around main others =
            Workout.arrange (List.foldl Workout.insert [] (main :: others))
                |> Result.toMaybe
                |> Maybe.map (Samples.workout ("around " ++ main.name))
                |> Maybe.map (\made -> [ made, { made | id = Id.fromString ("own-" ++ main.name), remix = Just { original = Workout.original made, changes = lighterMain made } } ])
                |> Maybe.withDefault []

        lighterMain : Workout -> Workout.Changes
        lighterMain made =
            NonEmpty.toList made.blocks
                |> List.indexedMap Tuple.pair
                |> List.filter (Tuple.second >> Block.isMain)
                |> List.concatMap (\( number, main ) -> Prescription.exercises main.prescription |> List.take 1 |> List.map (\exercise -> ( number, ( exercise, Lighter ) )))

        ( mains, sides ) =
            List.partition Block.isMain Library.blocks

        blocks : List Block
        blocks =
            coolDown "walk" :: coolDown "stretch" :: Library.blocks
    in
    { equipment = Equipment.all
    , exercises = Exercises.all
    , blocks = blocks
    , workouts =
        Library.all
            ++ List.concatMap (\main -> around main (coolDown "walk" :: sides)) (List.take 3 mains)
            |> List.map (\made -> { made | name = Remix.nameOf (Workout.original made) (Workout.changes made) (NonEmpty.toList made.blocks) })
    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
    }


coolDown : String -> Block
coolDown name =
    Samples.block name CoolDown (Samples.amrap 60 [ Set.reps 10 Exercises.airSquat ])


from : WorkoutOfTheDay.From
from =
    { date = Nothing
    , choices = Just (Choices.forDay today collection)
    , collection = collection
    , results = Nothing
    , history = Nothing
    , filter = Filter.init
    , favourites = Favourites.none
    , avoided = Preference.nothing
    }


avoiding : Fuzzer Chosen
avoiding =
    let
        some : List { a | id : Id what } -> Fuzzer (List (Id what))
        some items =
            Fuzz.listOfLengthBetween 0 6 (Fuzz.oneOfValues (List.map .id items))
    in
    Fuzz.map3 Chosen (some collection.exercises) (some collection.blocks) (some unstarred.workouts)


nothing : Chosen
nothing =
    Preference.nothing


besidesWarmUp : Workout -> List BlockId
besidesWarmUp =
    .blocks >> NonEmpty.toList >> List.filter (.kind >> (/=) WarmUp) >> List.map .id


hasAvoidedBlock : Chosen -> Workout -> Bool
hasAvoidedBlock avoided =
    .blocks >> NonEmpty.toList >> List.any (.id >> BlockId.withoutSubstitutes >> (\id -> List.member id avoided.blocks))


inOrderAfter : History -> Results -> List Workout -> List String
inOrderAfter history results workouts =
    let
        lastDays : List Day
        lastDays =
            LastDays.before today
                { collection =
                    { equipment = []
                    , exercises = Exercises.all
                    , blocks = []
                    , workouts = [ seen ]
                    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
                    }
                , results = results
                , history = history
                }
    in
    WorkoutOfTheDay.inOrder today lastDays Favourites.none workouts |> List.map .name


did : Int -> Workout -> Results -> Results
did daysAgo done =
    Results.save (ago daysAgo)
        { startedAt = Time.millisToPosix daysAgo
        , workout = done
        , result = { attempt = Samples.attempt (Tuple.first done.blocks), score = Completed }
        , splits = []
        }


seen : Workout
seen =
    workout "seen" (block "cindy~pull-up--ring-row" Exercises.pullUp)


version : Workout
version =
    workout "version" (block "cindy" Exercises.pullUp)


workout : String -> Block -> Workout
workout name main =
    Samples.workout name ( main, [] )


block : String -> Exercise -> Block
block name exercise =
    Samples.block name (Main Metcon) (Samples.amrap 600 [ Set.reps 10 exercise ])


days : Fuzzer Date
days =
    Fuzz.intRange 700000 800000 |> Fuzz.map Date.fromRataDie


today : Date
today =
    Date.fromCalendarDate 2026 Time.Jan 10


ago : Int -> Date
ago daysAgo =
    Date.add Date.Days -daysAgo today


idsOf : List Workout -> List String
idsOf =
    List.map (.id >> Id.toString)
