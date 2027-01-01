module Wiki.Wheel exposing (Changed, Place, Step(..), Wheel, afterThis, anotherWorkout, changedByAvoiding, chosen, day, goTo, hasStar, nextDay, places, preferences, start, step, steps, toggle, toggleStar, waitsAt, yesterdays)

{-| An example of how the workout of the day is picked, by the same rules as on Today. It has the library that the app comes with,
so that it is the same for everyone, and nothing of your own changes.
-}

import Date exposing (Date)
import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Id exposing (BlockId, WorkoutId)
import Library.Collection exposing (Collection)
import List.Extra as List
import NonEmpty
import Preferences.Preference as Preference exposing (Chosen, Preference, Preferences, Subject)
import Time
import Today.History as History exposing (History)
import Today.LastDays as LastDays exposing (Day)
import Today.WorkoutOfTheDay as WorkoutOfTheDay exposing (Prepared, Turn, Wait(..))
import Workouts.Attempt as Attempt
import Workouts.Block exposing (Company(..))
import Workouts.BlockId as BlockId
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Library
import Workouts.Results as Results exposing (Results)
import Workouts.Score exposing (Score(..))
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


type Wheel
    = Wheel OneDay


type alias OneDay =
    { prepared : Prepared
    , day : Int
    , history : History
    , results : Results
    , starred : Favourites
    , preferences : Preferences
    , step : Step
    , skipped : Int
    , fitting : List Workout
    , changed : List Changed
    , turns : List Turn
    }


type alias Changed =
    { before : Workout, after : Maybe Workout }


type Step
    = WhatFits
    | NotLikeYesterday
    | NotInSevenDays
    | SomethingElse
    | ByChance


steps : List Step
steps =
    [ WhatFits, NotLikeYesterday, NotInSevenDays, SomethingElse, ByChance ]


{-| How wide a workout is on the wheel, as a part of all of it.
-}
type alias Place =
    { workout : Workout
    , part : Float
    , isComposed : Bool
    , hasFavourite : Bool
    , waits : Maybe Wait
    }


{-| After a week in which you did the workout of the day every day.
-}
start : () -> Wheel
start () =
    List.range 1 7
        |> List.foldl (\_ -> nextDay)
            (pickFor
                { prepared = WorkoutOfTheDay.prepare library
                , day = -6
                , history = History.none
                , results = Results.none
                , starred = Favourites.none
                , preferences = Preference.none
                , step = WhatFits
                , skipped = 0
                , fitting = []
                , changed = []
                , turns = []
                }
            )


library : Collection
library =
    { equipment = Equipment.all
    , exercises = Exercises.all
    , blocks = Workouts.Library.blocks
    , workouts = Workouts.Library.all
    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
    }


filter : Filter
filter =
    { times = [ Filter.UpTo 30 ]
    , equipment = List.map .id [ Equipment.dumbbells, Equipment.pullUpBar, Equipment.jumpRope, Equipment.kettlebell, Equipment.barbell ]
    , company = Solo
    , styles = []
    , kindsLeftOut = []
    }


favourites : OneDay -> Favourites
favourites wheel =
    Favourites.withChosen (Preference.favourites wheel.preferences) wheel.starred


dateOf : Int -> Date
dateOf number =
    Date.add Date.Days number (Date.fromCalendarDate 2027 Time.Jan 14)


day : Wheel -> Int
day (Wheel wheel) =
    wheel.day


step : Wheel -> Step
step (Wheel wheel) =
    wheel.step


hasStar : Wheel -> Bool
hasStar (Wheel wheel) =
    Favourites.has Equipment.dumbbells.id wheel.starred


preferences : Wheel -> Preferences
preferences (Wheel wheel) =
    wheel.preferences


{-| What fits depends on the day too, because composed workouts change.
-}
pickFor : OneDay -> Wheel
pickFor wheel =
    let
        lastDays : List Day
        lastDays =
            LastDays.before (dateOf wheel.day) { collection = library, results = wheel.results, history = wheel.history }

        fitting : List Workout
        fitting =
            fittingWithout (Preference.avoided wheel.preferences) wheel
    in
    Wheel { wheel | fitting = fitting, changed = changedFrom wheel fitting, turns = WorkoutOfTheDay.inTurns lastDays fitting }


fittingWithout : Chosen -> OneDay -> List Workout
fittingWithout avoided wheel =
    WorkoutOfTheDay.fittingWithComposed (dateOf wheel.day) { filter = filter, avoided = avoided } wheel.prepared


{-| Each workout that had something you avoid, with what is there now.
-}
changedByAvoiding : Wheel -> List Changed
changedByAvoiding (Wheel wheel) =
    wheel.changed


changedFrom : OneDay -> List Workout -> List Changed
changedFrom wheel fitting =
    let
        avoided : Chosen
        avoided =
            Preference.avoided wheel.preferences
    in
    if avoided == Preference.nothing then
        []

    else
        let
            -- With a substitute, a composed workout has another id.
            isStill : Workout -> Workout -> Bool
            isStill before after =
                WorkoutId.isComposed before.id == WorkoutId.isComposed after.id && mainIds before == mainIds after

            mainIds : Workout -> List BlockId
            mainIds =
                Workout.mainBlocks >> List.map (.id >> BlockId.withoutSubstitutes)
        in
        fittingWithout Preference.nothing wheel
            |> List.filter (has avoided)
            |> List.map (\before -> { before = before, after = List.find (isStill before) fitting })


has : Chosen -> Workout -> Bool
has { exercises, blocks, workouts } workout =
    List.member (WorkoutId.asSaved workout.id) workouts
        || List.any (\{ id } -> List.member (BlockId.withoutSubstitutes id) blocks) (NonEmpty.toList workout.blocks)
        || List.any (\{ id } -> List.member id exercises) (Workout.exercises workout)


goTo : Step -> Wheel -> Wheel
goTo next (Wheel wheel) =
    Wheel { wheel | step = next, skipped = 0 }


afterThis : Wheel -> Maybe Step
afterThis (Wheel wheel) =
    List.drop (List.numberOfFirst ((==) wheel.step) steps + 1) steps |> List.head


toggleStar : Wheel -> Wheel
toggleStar (Wheel wheel) =
    Wheel { wheel | starred = Favourites.toggle Equipment.dumbbells.id wheel.starred, skipped = 0 }


toggle : Subject -> Preference -> Wheel -> Wheel
toggle subject preference (Wheel wheel) =
    pickFor { wheel | preferences = Preference.toggle subject preference wheel.preferences, skipped = 0 }


anotherWorkout : Wheel -> Wheel
anotherWorkout (Wheel wheel) =
    Wheel { wheel | skipped = wheel.skipped + 1 }


{-| You do the one you got, and that counts from the next day.
-}
nextDay : Wheel -> Wheel
nextDay (Wheel wheel) =
    let
        done : Maybe Workout
        done =
            picked wheel

        change : (Workout -> a -> a) -> a -> a
        change with =
            done |> Maybe.map with |> Maybe.withDefault identity

        date : Date
        date =
            dateOf wheel.day
    in
    pickFor
        { wheel
            | day = wheel.day + 1
            , history = change (\workout -> History.recommend date workout >> History.finish date workout) wheel.history
            , results = change (saveAll date) wheel.results
            , step = WhatFits
            , skipped = 0
        }


saveAll : Date -> Workout -> Results -> Results
saveAll date workout results =
    Workout.mainBlocks workout
        |> List.indexedMap
            (\number block ->
                { startedAt = Time.millisToPosix (Date.toRataDie date * 100 + number)
                , workout = workout
                , result = { attempt = Attempt.start (always Nothing) [] block, score = Completed }
                , splits = []
                }
            )
        |> List.foldl (Results.save date) results


picked : OneDay -> Maybe Workout
picked wheel =
    wheel.turns
        |> List.concatMap (.workouts >> WorkoutOfTheDay.inOrderOfTurn (dateOf wheel.day) (favourites wheel))
        |> WorkoutOfTheDay.choose { skipped = wheel.skipped }


{-| Only when the wheel has spun.
-}
chosen : Wheel -> Maybe Workout
chosen (Wheel wheel) =
    case wheel.step of
        ByChance ->
            picked wheel

        WhatFits ->
            Nothing

        NotLikeYesterday ->
            Nothing

        NotInSevenDays ->
            Nothing

        SomethingElse ->
            Nothing


yesterdays : Wheel -> Maybe String
yesterdays (Wheel wheel) =
    History.on (dateOf (wheel.day - 1)) wheel.history |> List.head |> Maybe.map .name


{-| The wheel has every workout that fits, and when it spins only those that wait as long as the one it lands on.
-}
places : Wheel -> List Place
places (Wheel wheel) =
    let
        landsOn : Maybe Workout
        landsOn =
            chosen (Wheel wheel)

        isIn : WorkoutId -> Turn -> Bool
        isIn id =
            .workouts >> List.any (.id >> (==) id)

        isOnWheel : Workout -> Bool
        isOnWheel workout =
            landsOn
                |> Maybe.andThen (\{ id } -> List.find (isIn id) wheel.turns)
                |> Maybe.map (isIn workout.id)
                |> Maybe.withDefault True

        weighed : List ( WorkoutOfTheDay.Candidate, Workout )
        weighed =
            wheel.fitting
                |> List.filter isOnWheel
                |> List.map (\workout -> ( WorkoutOfTheDay.candidate (favourites wheel) workout, workout ))

        total : Float
        total =
            List.map (Tuple.first >> WorkoutOfTheDay.weight) weighed |> List.sum
    in
    List.map
        (\( candidate, workout ) ->
            { workout = workout
            , part = WorkoutOfTheDay.weight candidate / total
            , isComposed = candidate.isComposed
            , hasFavourite = candidate.needsFavourite
            , waits = List.find (isIn workout.id) wheel.turns |> Maybe.andThen .waits
            }
        )
        weighed


{-| What waits only does so from the step that says so.
-}
waitsAt : Step -> Place -> Bool
waitsAt now { waits } =
    let
        from : Step -> Bool
        from first =
            List.numberOfFirst ((==) first) steps <= List.numberOfFirst ((==) now) steps
    in
    case waits of
        Just LikeYesterday ->
            from NotLikeYesterday

        Just (InTheLastDays _) ->
            from NotInSevenDays

        Just LikeTheDaysBefore ->
            from SomethingElse

        Nothing ->
            False
