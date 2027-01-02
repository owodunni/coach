module Fuzzers exposing (attempt, block, blocks, exercise, favourites, filter, format, prescription, workout, workoutOf, workouts)

import Distinct
import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Library
import Exercises.Muscle as Muscle
import Exercises.Source as Source exposing (Source)
import Exercises.Video as Video exposing (Video)
import Exercises.Zones as Zones exposing (Working)
import Fuzz exposing (Fuzzer)
import Id
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..), TimedRounds(..))
import Workouts.Attempt exposing (Attempt, Change(..))
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Prescription as Prescription exposing (Prescription, Round)
import Workouts.Set as Set exposing (Amounts, Load(..), Set, Target(..))
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout exposing (Workout)


format : Fuzzer Format
format =
    formatWith exercise


formatWith : Fuzzer Exercise -> Fuzzer Format
formatWith someExercise =
    Fuzz.oneOf
        ([ Fuzz.map3 (\rounds rests seconds -> ForTime { rounds = rounds, rests = rests, capSeconds = seconds }) roundCount someRests secondCount
         , Fuzz.map (\seconds -> Amrap { seconds = seconds }) secondCount
         , Fuzz.map3 (\times work rest -> AmrapWithRest { times = times, workSeconds = work, restSeconds = rest }) (Fuzz.intRange 2 12) secondCount secondCount
         , Fuzz.map4 (\timedRounds rounds rests cap -> OwnPace timedRounds { rounds = rounds, rests = rests, capSeconds = cap }) (Fuzz.oneOfValues [ EndedByAthlete, EndedByClock ]) roundCount someRests secondCount
         , Fuzz.map2 (\rounds seconds -> Emom { rounds = rounds, everySeconds = seconds }) roundCount secondCount
         , Fuzz.map3 (\rounds work rest -> Intervals { rounds = rounds, workSeconds = work, restSeconds = rest }) roundCount secondCount secondCount
         ]
            ++ (Video.fromId "82jNjDS19lg" |> Maybe.map (followAlong someExercise >> List.singleton) |> Maybe.withDefault [])
        )


followAlong : Fuzzer Exercise -> Video -> Fuzzer Format
followAlong someExercise video =
    Fuzz.map3 (\seconds equipment exercises -> FollowAlong { video = video, seconds = seconds, equipment = equipment, exercises = exercises })
        secondCount
        (Fuzz.listOfLengthBetween 0 2 (Fuzz.oneOfValues Equipment.all))
        (Fuzz.listOfLengthBetween 0 1 someExercise)


roundCount : Fuzzer Int
roundCount =
    Fuzz.intRange 1 12


someRests : Fuzzer Format.Rests
someRests =
    nonEmpty (Fuzz.intRange 0 300)


secondCount : Fuzzer Int
secondCount =
    Fuzz.intRange 1 1800


workout : Fuzzer Workout
workout =
    workoutOf (block exercise)


{-| With the blocks in an order that makes a workout. What cannot go in the middle goes last, as a cool-down.
-}
workoutOf : Fuzzer Block -> Fuzzer Workout
workoutOf someBlock =
    Fuzz.map5
        (\warmUp others main video sources ->
            let
                lastMain : Block
                lastMain =
                    if Block.isMain main then
                        main

                    else
                        { main | kind = Main Metcon, style = Style.CrossFit }
            in
            { id = Id.fromString "test"
            , name = "Test workout"
            , blocks =
                List.filter (\other -> other.kind /= WarmUp && other.kind /= CoolDown) others
                    ++ (lastMain :: List.filter (.kind >> (==) CoolDown) others)
                    |> List.append (warmUp |> Maybe.map (\found -> [ { found | kind = WarmUp, style = Style.CrossFit } ]) |> Maybe.withDefault [])
                    |> Workout.arrange
                    |> Result.withDefault ( main, [] )
            , video = video
            , sources = sources
            , remix = Nothing
            }
        )
        (Fuzz.maybe someBlock)
        (Fuzz.listOfLengthBetween 0 3 someBlock)
        someBlock
        someVideo
        someSources


blocks : Fuzzer (List Block)
blocks =
    Fuzz.listOfLengthBetween 0 8 (block (Fuzz.oneOfValues Exercises.Library.all))
        |> Fuzz.map (List.indexedMap (\index found -> { found | id = Id.fromString (String.fromInt index) }))


block : Fuzzer Exercise -> Fuzzer Block
block someExercise =
    Fuzz.map7 (\( itsKind, itsStyle ) -> Block (Id.fromString "test") "Test block" itsKind itsStyle)
        kindAndStyle
        (Fuzz.oneOfValues Block.allCompanies)
        (prescription someExercise)
        (Fuzz.maybe (Fuzz.constant "5–7 rounds"))
        (Fuzz.listOfLengthBetween 0 3 (Fuzz.intRange 0 8 |> Fuzz.map (String.fromInt >> Id.fromString)))
        someVideo
        someSources


someVideo : Fuzzer (Maybe Video)
someVideo =
    Fuzz.oneOfValues [ Nothing, Video.fromId "82jNjDS19lg" ]


someSources : Fuzzer (List Source)
someSources =
    Fuzz.oneOfValues [ "https://www.crossfit.com/250216", "https://example.com/a?b=c#d" ]
        |> Fuzz.map (Source.addressFrom >> Maybe.map (Source "A page"))
        |> Fuzz.listOfLengthBetween 0 2
        |> Fuzz.map (List.filterMap identity)


kindAndStyle : Fuzzer ( Kind, Style )
kindAndStyle =
    Fuzz.oneOf
        [ Fuzz.pair (Fuzz.constant (Main Flow)) (Fuzz.oneOfValues (List.filter Style.isForFlows Style.all))
        , Fuzz.pair
            (Fuzz.oneOfValues (List.filter ((/=) (Main Flow)) Block.allKinds))
            (Fuzz.oneOfValues (List.filter (Style.isForFlows >> not) Style.all))
        ]


nonEmpty : Fuzzer a -> Fuzzer (NonEmpty a)
nonEmpty item =
    Fuzz.pair item (Fuzz.listOfLengthBetween 0 2 item)


attempt : Fuzzer Attempt
attempt =
    Fuzz.map2 (\someBlock -> Attempt someBlock [])
        (block exercise)
        (Fuzz.listOfLengthBetween 0 1 (Fuzz.map (\changed -> ( changed, Lighter )) exercise))


prescription : Fuzzer Exercise -> Fuzzer Prescription
prescription someExercise =
    Fuzz.map2 Prescription (formatWith someExercise) (nonEmpty (round someExercise))
        |> Fuzz.filterMap Prescription.withoutStrayRest


round : Fuzzer Exercise -> Fuzzer Round
round someExercise =
    Fuzz.listOfLengthBetween 0 3 (set someExercise)


set : Fuzzer Exercise -> Fuzzer Set
set someExercise =
    Fuzz.map5 Set
        target
        (Fuzz.maybe target)
        (Fuzz.maybe (Fuzz.oneOfValues [ Heavy, Kilograms { men = 43, women = 30 }, Kilograms { men = 22.5, women = 15 } ]))
        (Fuzz.map2 (\first others -> ( first, List.filter ((/=) first) others )) someExercise (Fuzz.listOfLengthBetween 0 1 someExercise))
        (Fuzz.maybe (Fuzz.oneOfValues [ "slow", "shared" ]))


target : Fuzzer Target
target =
    Fuzz.oneOf
        [ Fuzz.map Reps (Fuzz.intRange 1 100)
        , Fuzz.map Meters (amounts 5000)
        , Fuzz.map Calories (amounts 100)
        , Fuzz.map Seconds (Fuzz.intRange 1 300)
        , Fuzz.constant AsManyAsYouCan
        ]


amounts : Int -> Fuzzer Amounts
amounts highest =
    Fuzz.oneOf
        [ Fuzz.map Set.forEveryone (Fuzz.intRange 1 highest)
        , Fuzz.map2 Amounts (Fuzz.intRange 1 highest) (Fuzz.intRange 1 highest)
        ]


exercise : Fuzzer Exercise
exercise =
    Fuzz.map2
        (\equipment zones ->
            { id = Id.fromString "test", name = "Tests", equipment = equipment, summary = "", steps = [], skills = [], scalings = [], substitutes = [], video = Nothing, sources = [], zones = zones }
        )
        (Fuzz.listOfLengthBetween 0 2 (Fuzz.oneOfValues Equipment.all))
        (Fuzz.maybe
            (Fuzz.oneOf
                [ Fuzz.map Zones.from (working Zones.all)
                , Fuzz.map Zones.fromMuscles (working Muscle.all)
                ]
            )
        )


working : List part -> Fuzzer (Working part)
working parts =
    Fuzz.map2 Working (someOf parts) (someOf parts)


someOf : List a -> Fuzzer (List a)
someOf =
    List.map (Fuzz.constant >> Fuzz.maybe) >> Fuzz.sequence >> Fuzz.map (List.filterMap identity)


workouts : Fuzzer (List Workout)
workouts =
    Fuzz.listOfLengthBetween 0 8 workout
        |> Fuzz.map (List.indexedMap (\index found -> { found | id = Id.fromString (String.fromInt index) }))


filter : Fuzzer Filter
filter =
    Fuzz.map5 Filter
        (someOf Filter.allTimes)
        (someOf (List.map .id Equipment.all))
        (Fuzz.oneOfValues Block.allCompanies)
        (Fuzz.listOfLengthBetween 0 2 (Fuzz.oneOfValues Style.all) |> Fuzz.map (Distinct.by identity))
        (Fuzz.oneOf [ Fuzz.constant [], someOf Filter.offeredKinds ])


favourites : Fuzzer Favourites
favourites =
    Fuzz.listOfLengthBetween 0 4 (Fuzz.oneOfValues Equipment.all)
        |> Fuzz.map (List.map .id >> Favourites.fromIds)
