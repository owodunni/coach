module Workouts.Attempt exposing (Attempt, Change(..), Choices, Rating(..), changeName, changeableExercises, chosenFor, overview, pickableOptions, prescriptionToDo, rating, ratingName, start, substituteIn)

import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import NonEmpty exposing (NonEmpty)
import Sentence
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Overview, Prescription)
import Workouts.Set as Set exposing (Set, Target)


type alias Attempt =
    { block : Block
    , picks : List ( NonEmpty Exercise, Exercise )
    , changes : List ( Exercise, Change )
    }


{-| The smaller targets are those of the sets with the exercise.
-}
type Change
    = Scale String
    | ScaleTo (NonEmpty Target)
    | SubstituteWith Float Exercise


{-| What an athlete can do with an exercise of a block instead of what is prescribed.
-}
type alias Choices msg =
    { exercise : Exercise
    , offered : List Change
    , chosen : Maybe Change
    , choose : Maybe Change -> msg
    }


type Rating
    = Rx
    | Scaled


{-| The block may be another than when you chose: a change of an exercise that it no longer has is left out.
A change to an option picks it, unless you picked another.
-}
start : (NonEmpty Exercise -> Maybe Exercise) -> List ( Exercise, Change ) -> Block -> Attempt
start pickedOf changes block =
    let
        picks : List ( NonEmpty Exercise, Exercise )
        picks =
            pickableOptions block |> List.filterMap (\options -> pickFrom options |> Maybe.map (Tuple.pair options))

        pickFrom : NonEmpty Exercise -> Maybe Exercise
        pickFrom options =
            NonEmpty.toList options
                |> List.filter (\option -> pickedOf options == Just option)
                |> List.append (NonEmpty.toList options |> List.filter (\option -> pickedOf options == Nothing && List.any (Tuple.first >> hasSameId option) changes))
                |> List.head

        withPicks : Attempt
        withPicks =
            { block = block, picks = picks, changes = [] }
    in
    { withPicks | changes = exercisesToDo withPicks |> List.filterMap (\( exercise, itsSets ) -> changes |> List.filter (Tuple.first >> hasSameId exercise) |> List.head |> Maybe.andThen (Tuple.second >> forSets itsSets) |> Maybe.map (Tuple.pair exercise)) }


hasSameId : Exercise -> Exercise -> Bool
hasSameId one other =
    one.id == other.id


forSets : List Set -> Change -> Maybe Change
forSets sets change =
    case change of
        ScaleTo _ ->
            toSmallerTargets sets

        _ ->
            Just change


toSmallerTargets : List Set -> Maybe Change
toSmallerTargets =
    List.filterMap .smallerTarget >> Distinct.by identity >> NonEmpty.fromList >> Maybe.map ScaleTo


{-| With their sets, but not those that you still have to pick from.
-}
exercisesToDo : Attempt -> List ( Exercise, List Set )
exercisesToDo attempt =
    let
        sets : List Set
        sets =
            Prescription.allSets (prescriptionWithPicks attempt)
    in
    sets
        |> List.filterMap Set.onlyExercise
        |> Distinct.byId
        |> List.map (\exercise -> ( exercise, List.filter (Set.onlyExercise >> (==) (Just exercise)) sets ))


chosenFor : what -> List ( what, choice ) -> Maybe choice
chosenFor what =
    List.filter (Tuple.first >> (==) what) >> List.head >> Maybe.map Tuple.second


pickableOptions : Block -> List (NonEmpty Exercise)
pickableOptions { prescription } =
    Prescription.allSets prescription
        |> List.filter (Set.onlyExercise >> (==) Nothing)
        |> List.map .options
        |> Distinct.by (NonEmpty.map .id)


prescriptionWithPicks : Attempt -> Prescription
prescriptionWithPicks { block, picks } =
    Prescription.mapSets
        (\set -> { set | options = chosenFor set.options picks |> Maybe.map (\picked -> ( picked, [] )) |> Maybe.withDefault set.options })
        block.prescription


prescriptionToDo : Attempt -> Prescription
prescriptionToDo attempt =
    Prescription.mapSets (changeSet attempt) (prescriptionWithPicks attempt)


overview : Attempt -> Overview
overview attempt =
    Prescription.overviewWith (changeSet attempt) (prescriptionWithPicks attempt)


changeSet : Attempt -> Set -> Set
changeSet { changes } set =
    Set.onlyExercise set
        |> Maybe.andThen (\exercise -> chosenFor exercise changes)
        |> Maybe.map (\change -> apply change set)
        |> Maybe.withDefault set


apply : Change -> Set -> Set
apply change set =
    case change of
        Scale how ->
            { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }

        ScaleTo _ ->
            Set.withSmallerTarget set

        SubstituteWith timesAsMuch exercise ->
            Set.withSubstitute timesAsMuch exercise set


changeableExercises : List Exercise -> Attempt -> List ( Exercise, List Change )
changeableExercises exercises attempt =
    exercisesToDo attempt
        |> List.map (\( exercise, itsSets ) -> ( exercise, changesFor exercises exercise itsSets attempt.block |> withChosen (chosenFor exercise attempt.changes) ))
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


{-| A remix can have a change that is not offered any more.
-}
withChosen : Maybe Change -> List Change -> List Change
withChosen chosen offered =
    case chosen of
        Just change ->
            if List.member change offered then
                offered

            else
                offered ++ [ change ]

        Nothing ->
            offered


changesFor : List Exercise -> Exercise -> List Set -> Block -> List Change
changesFor exercises exercise itsSets block =
    let
        toChange : ( Float, Exercise ) -> Change
        toChange ( timesAsMuch, substitute ) =
            if List.all (\set -> (Set.withSubstitute timesAsMuch substitute set).target == set.target) itsSets then
                SubstituteWith 1 substitute

            else
                SubstituteWith timesAsMuch substitute
    in
    List.concat
        [ if List.any Set.isWeighed itsSets then
            [ Scale "lighter" ]

          else
            []
        , toSmallerTargets itsSets |> Maybe.map List.singleton |> Maybe.withDefault []
        , List.map Scale exercise.scalings
        , Exercise.substitutes exercises exercise |> List.filter (Tuple.second >> isOptionBeside exercise block >> not) |> List.map toChange
        ]


isOptionBeside : Exercise -> Block -> Exercise -> Bool
isOptionBeside exercise { prescription } { id } =
    Prescription.allSets prescription
        |> List.filter (Set.hasOption exercise.id)
        |> List.all (Set.hasOption id)


substituteIn : Change -> Maybe Exercise
substituteIn change =
    case change of
        Scale _ ->
            Nothing

        ScaleTo _ ->
            Nothing

        SubstituteWith _ exercise ->
            Just exercise


changeName : Change -> String
changeName change =
    case change of
        Scale how ->
            Sentence.capitalized how

        ScaleTo targets ->
            NonEmpty.toList targets |> List.map Set.targetInWords |> String.join ", "

        SubstituteWith timesAsMuch exercise ->
            Exercise.substituteName ( timesAsMuch, exercise )


rating : Attempt -> Rating
rating { block, changes } =
    if List.isEmpty changes && block.remixOf == Nothing then
        Rx

    else
        Scaled


ratingName : Rating -> String
ratingName given =
    case given of
        Rx ->
            "Rx"

        Scaled ->
            "Scaled"
