module Workouts.Prescription exposing (Overview(..), Prescription, Round, Row, SameRounds, Work, allSets, amountWithLoad, canBeDoneWith, describeRound, describeRow, exercises, inTurn, isPossible, mapSets, overview, overviewWith, roundRows, rowDetail, startsOver, withoutStrayRest, work)

import Exercises.Exercise exposing (Exercise)
import Id exposing (EquipmentId, ExerciseId)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Set as Set exposing (Load(..), Possible, Set, Target)


type alias Prescription =
    { format : Format
    , rounds : NonEmpty Round
    }


{-| Without sets, it is a rest round, or all of a follow-along.
-}
type alias Round =
    List Set


{-| What is in a video has no amount.
-}
type alias Row =
    { amount : String
    , load : Maybe Load
    , note : Maybe String
    , options : NonEmpty Exercise
    , insteadOf : Maybe Exercise
    }


{-| What tells whether two prescriptions ask for the same. The rest of an exercise, such as its name, can be corrected later.
-}
type alias Work =
    { format : String, rests : List Int, rounds : List (List { target : Target, load : Maybe Load, note : Maybe String, options : NonEmpty ExerciseId }) }


work : Prescription -> Work
work { format, rounds } =
    { format = Format.describe format
    , rests = Format.restsBetweenRounds format
    , rounds = NonEmpty.toList rounds |> List.map (List.map (\set -> { target = set.target, load = set.load, note = set.note, options = NonEmpty.map .id set.options }))
    }


roundRows : Int -> Prescription -> List Row
roundRows number { rounds } =
    NonEmpty.getCycling (number - 1) rounds |> List.map (\set -> row identity set [ set ])


allSets : Prescription -> List Set
allSets { rounds } =
    NonEmpty.toList rounds |> List.concat


exercises : Prescription -> List Exercise
exercises prescription =
    Format.exercises prescription.format ++ List.concatMap (.options >> NonEmpty.toList) (allSets prescription)


canBeDoneWith : List EquipmentId -> Prescription -> Bool
canBeDoneWith equipment =
    isPossible { equipment = equipment, avoided = [] }


{-| Of a set with options, one is enough. A video goes on as it is, so nothing in it can be avoided.
-}
isPossible : Possible -> Prescription -> Bool
isPossible possible prescription =
    Set.hasEquipmentFor possible.equipment { equipment = Format.equipment prescription.format }
        && not (List.any (\{ id } -> List.member id possible.avoided) (Format.exercises prescription.format))
        && List.all (.options >> NonEmpty.toList >> List.any (Set.isPossible possible)) (allSets prescription)


mapSets : (Set -> Set) -> Prescription -> Prescription
mapSets change prescription =
    { prescription | rounds = NonEmpty.map (List.map change) prescription.rounds }


{-| Only an EMOM ends a rest round by itself. Nothing when no round has a set, unless a video shows what to do.
-}
withoutStrayRest : Prescription -> Maybe Prescription
withoutStrayRest prescription =
    case ( prescription.format, NonEmpty.toList prescription.rounds |> List.filter ((/=) []) |> NonEmpty.fromList ) of
        ( Emom _, Just _ ) ->
            Just prescription

        ( FollowAlong _, Nothing ) ->
            Just { prescription | rounds = ( [], [] ) }

        ( _, withSets ) ->
            Maybe.map (\rounds -> { prescription | rounds = rounds }) withSets


{-| Rounds that differ only in their repetitions, a rep scheme, are written as one: 21-15-9.
-}
type Overview
    = EveryRound (List Row)
    | RoundByRound (List SameRounds)


{-| One round, or several in a row that are the same, and the rest after them when it differs between rounds.
-}
type alias SameRounds =
    { first : Int, last : Int, rows : List Row, restSeconds : Int }


overview : Prescription -> Overview
overview =
    overviewWith identity


{-| With every set changed. Whether the rounds share their rows is decided by the prescription, before the change.
-}
overviewWith : (Set -> Set) -> Prescription -> Overview
overviewWith change ({ format } as prescription) =
    let
        ( first, others ) =
            prescription.rounds

        toSameRounds : Int -> Round -> SameRounds
        toSameRounds index round =
            { first = index + 1
            , last = index + 1
            , rows = List.map (\set -> row change set [ set ]) round
            , restSeconds =
                if Format.restsVary format then
                    Format.restAfter (index + 1) format

                else
                    0
            }
    in
    if not (Format.restsVary format) && List.all (sameButForReps first) others then
        first
            |> List.indexedMap (\index set -> row change set (List.filterMap (List.drop index >> List.head) (first :: others)))
            |> List.append (List.map inVideo (Format.exercises format))
            |> EveryRound

    else
        RoundByRound (writtenOut prescription |> List.indexedMap toSameRounds |> List.foldr joinSame [])


inVideo : Exercise -> Row
inVideo exercise =
    { amount = "", load = Nothing, note = Nothing, options = ( exercise, [] ), insteadOf = Nothing }


{-| All the rounds, when the rests differ: they need not start over together with the rounds.
-}
writtenOut : Prescription -> List Round
writtenOut { format, rounds } =
    case ( Format.restsVary format, Format.fixedRoundCount format ) of
        ( True, Just count ) ->
            List.range 0 (count - 1) |> List.map (\index -> NonEmpty.getCycling index rounds)

        _ ->
            NonEmpty.toList rounds


joinSame : SameRounds -> List SameRounds -> List SameRounds
joinSame current after =
    case after of
        next :: later ->
            if current.rows == next.rows && current.restSeconds == 0 then
                { next | first = current.first } :: later

            else
                current :: after

        [] ->
            [ current ]


sameButForReps : List Set -> List Set -> Bool
sameButForReps one other =
    (List.length one == List.length other)
        && List.all identity (List.map2 Set.differOnlyInReps one other)


startsOver : Prescription -> Bool
startsOver { format, rounds } =
    case rounds of
        ( _, [] ) ->
            False

        ( _, others ) ->
            not (Format.restsVary format) && Format.fixedRoundCount format /= Just (1 + List.length others)


row : (Set -> Set) -> Set -> List Set -> Row
row change set inEachRound =
    let
        { load, note, options } =
            change set
    in
    { amount = inEachRound |> List.map (change >> .target) |> inTurn
    , load = load
    , note = note
    , options = options
    , insteadOf =
        if options == set.options then
            Nothing

        else
            Set.onlyExercise set
    }


inTurn : List Target -> String
inTurn targets =
    case List.map Set.targetName targets of
        first :: others ->
            if List.all ((==) first) others then
                first

            else
                String.join "-" (first :: others)

        [] ->
            ""


amountWithLoad : Row -> String
amountWithLoad { amount, load } =
    case load of
        Nothing ->
            amount

        Just Heavy ->
            amount ++ " " ++ Set.loadName Heavy

        Just kilograms ->
            amount ++ " at " ++ Set.loadName kilograms


{-| The note comes after the exercise it was written for: “1.5 × your bodyweight” is for the back squat, not for its substitute.
-}
rowDetail : Row -> String
rowDetail { load, note, insteadOf } =
    List.filterMap identity [ Maybe.map Set.loadName load, Maybe.map (\{ name } -> "instead of " ++ name) insteadOf, note ] |> String.join ", "


describeRound : List Row -> String
describeRound rows =
    if List.isEmpty rows then
        "rest"

    else
        List.map describeRow rows |> String.join ", "


describeRow : Row -> String
describeRow given =
    amountWithLoad given ++ " " ++ Set.name given
