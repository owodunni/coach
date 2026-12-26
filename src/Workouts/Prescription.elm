module Workouts.Prescription exposing (Overview(..), Prescription, Round, Row, SameRounds, allSets, amountWithLoad, describeRound, describeRow, mapSets, overview, overviewWith, roundRows, rowDetail, startsOver, withoutStrayRest)

import Exercises.Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Set as Set exposing (Load(..), Set)


type alias Prescription =
    { format : Format
    , rounds : NonEmpty Round
    }


{-| Without sets, it is a rest round.
-}
type alias Round =
    List Set


type alias Row =
    { amount : String
    , load : Maybe Load
    , note : Maybe String
    , options : NonEmpty Exercise
    , insteadOf : Maybe Exercise
    }


roundRows : Int -> Prescription -> List Row
roundRows number { rounds } =
    NonEmpty.getCycling (number - 1) rounds |> List.map (\set -> row identity set [ set ])


allSets : Prescription -> List Set
allSets { rounds } =
    NonEmpty.toList rounds |> List.concat


mapSets : (Set -> Set) -> Prescription -> Prescription
mapSets change prescription =
    { prescription | rounds = NonEmpty.map (List.map change) prescription.rounds }


{-| Only an EMOM ends a rest round by itself. Nothing when no round has a set.
-}
withoutStrayRest : Prescription -> Maybe Prescription
withoutStrayRest prescription =
    case ( prescription.format, NonEmpty.toList prescription.rounds |> List.filter ((/=) []) |> NonEmpty.fromList ) of
        ( Emom _, Just _ ) ->
            Just prescription

        ( _, withSets ) ->
            Maybe.map (\rounds -> { prescription | rounds = rounds }) withSets


{-| Rounds that differ only in their repetitions, a rep scheme, are written as one: 21-15-9.
-}
type Overview
    = EveryRound (List Row)
    | RoundByRound (NonEmpty SameRounds)


{-| One round, or several in a row that are the same, and the rest after them when it differs between rounds.
-}
type alias SameRounds =
    { first : Int, last : Int, rows : List Row, restSeconds : Int }


overview : Prescription -> Overview
overview =
    overviewWith identity


{-| With every set changed, but the rounds and rows still those of the prescription.
-}
overviewWith : (Set -> Set) -> Prescription -> Overview
overviewWith change ({ format } as prescription) =
    let
        ( first, others ) =
            rounds

        rounds : NonEmpty Round
        rounds =
            writtenOut prescription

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
            |> EveryRound

    else
        RoundByRound (NonEmpty.indexedMap toSameRounds rounds |> joinSame)


{-| All the rounds, when the rests differ: they need not start over together with the rounds.
-}
writtenOut : Prescription -> NonEmpty Round
writtenOut { format, rounds } =
    if Format.restsVary format then
        List.range 0 (Maybe.withDefault 1 (Format.fixedRoundCount format) - 1)
            |> List.map (\index -> NonEmpty.getCycling index rounds)
            |> NonEmpty.fromList
            |> Maybe.withDefault rounds

    else
        rounds


joinSame : NonEmpty SameRounds -> NonEmpty SameRounds
joinSame ( firstRound, others ) =
    let
        joinNext : SameRounds -> ( SameRounds, List SameRounds ) -> ( SameRounds, List SameRounds )
        joinNext next ( current, before ) =
            if current.rows == next.rows && current.restSeconds == 0 then
                ( { next | first = current.first }, before )

            else
                ( next, current :: before )

        ( last, newestFirst ) =
            List.foldl joinNext ( firstRound, [] ) others
    in
    List.foldl NonEmpty.prepend ( last, [] ) newestFirst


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
    { amount = inEachRound |> List.map (change >> .target >> Set.targetName) |> inTurn
    , load = load
    , note = note
    , options = options
    , insteadOf =
        if options == set.options then
            Nothing

        else
            Set.onlyExercise set
    }


inTurn : List String -> String
inTurn amounts =
    case amounts of
        first :: others ->
            if List.all ((==) first) others then
                first

            else
                String.join "-" amounts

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


rowDetail : Row -> String
rowDetail { load, note, insteadOf } =
    List.filterMap identity [ Maybe.map Set.loadName load, note, Maybe.map (\{ name } -> "instead of " ++ name) insteadOf ] |> String.join ", "


describeRound : List Row -> String
describeRound rows =
    if List.isEmpty rows then
        "rest"

    else
        List.map describeRow rows |> String.join ", "


describeRow : Row -> String
describeRow given =
    amountWithLoad given ++ " " ++ Set.name given
