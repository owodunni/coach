module Workouts.Attempt exposing (Attempt, Change(..), Choices, Rating(..), blockToDo, changeName, changeableExercises, changesInWords, chosenFor, lighter, overview, pickableOptions, prescriptionToDo, rating, ratingName, scaling, start, substituteIn, substitutesFor)

import ById
import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import Id exposing (ExerciseId)
import List.Extra as List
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


{-| The targets are those of all the sets with the exercise, also where they stay the same.
-}
type Change
    = Lighter
    | Scale String
    | ScaleTo (NonEmpty Target)
    | SubstituteWith Float Exercise


{-| From the text that an exercise has for it, and that a remix was saved with.
-}
scaling : String -> Change
scaling how =
    if how == lighter then
        Lighter

    else
        Scale how


lighter : String
lighter =
    "lighter"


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
-}
start : (NonEmpty Exercise -> Maybe Exercise) -> List ( Exercise, Change ) -> Block -> Attempt
start pickedOf changes block =
    let
        picks : List ( NonEmpty Exercise, Exercise )
        picks =
            pickableOptions block |> List.filterMap (\options -> pickFrom options |> Maybe.map (Tuple.pair options))

        pickFrom : NonEmpty Exercise -> Maybe Exercise
        pickFrom options =
            let
                isPicked : Exercise -> Bool
                isPicked option =
                    pickedOf options |> Maybe.map ((==) option) |> Maybe.withDefault (changeOf option /= Nothing)
            in
            NonEmpty.toList options |> List.find isPicked

        changeOf : Exercise -> Maybe Change
        changeOf { id } =
            chosenFor id (List.map (Tuple.mapFirst .id) changes)

        withPicks : Attempt
        withPicks =
            { block = block, picks = picks, changes = [] }

        changeFor : ( Exercise, List Set ) -> Maybe ( Exercise, Change )
        changeFor ( exercise, itsSets ) =
            changeOf exercise |> Maybe.andThen (forSets itsSets) |> Maybe.map (Tuple.pair exercise)
    in
    { withPicks | changes = exercisesToDo withPicks |> List.filterMap changeFor }


forSets : List Set -> Change -> Maybe Change
forSets sets change =
    case change of
        ScaleTo _ ->
            toSmallerTargets sets

        Lighter ->
            Just change

        Scale _ ->
            Just change

        SubstituteWith _ _ ->
            Just change


toSmallerTargets : List Set -> Maybe Change
toSmallerTargets sets =
    if List.all (.smallerTarget >> (==) Nothing) sets then
        Nothing

    else
        List.map (Set.withSmallerTarget >> .target) sets |> NonEmpty.fromList |> Maybe.map ScaleTo


{-| Not those that you still have to pick from.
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
    List.find (Tuple.first >> (==) what) >> Maybe.map Tuple.second


pickableOptions : Block -> List (NonEmpty Exercise)
pickableOptions { prescription } =
    Prescription.allSets prescription
        |> List.filter (Set.onlyExercise >> (==) Nothing)
        |> List.map .options
        |> Distinct.by (NonEmpty.map .id)


prescriptionWithPicks : Attempt -> Prescription
prescriptionWithPicks { block, picks } =
    if List.isEmpty picks then
        block.prescription

    else
        Prescription.mapSets
            (\set -> { set | options = chosenFor set.options picks |> Maybe.map (\picked -> ( picked, [] )) |> Maybe.withDefault set.options })
            block.prescription


blockToDo : Attempt -> Block
blockToDo ({ block } as attempt) =
    { block | prescription = prescriptionToDo attempt }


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
        Lighter ->
            addToNote lighter set

        Scale how ->
            addToNote how set

        ScaleTo _ ->
            Set.withSmallerTarget set

        SubstituteWith timesAsMuch exercise ->
            Set.withSubstitute timesAsMuch exercise set


addToNote : String -> Set -> Set
addToNote how set =
    { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }


changeableExercises : List Exercise -> Attempt -> List ( Exercise, List Change )
changeableExercises exercises attempt =
    let
        -- A remix can have a change that is not offered any more.
        chosen : Exercise -> List Change
        chosen exercise =
            chosenFor exercise attempt.changes |> Maybe.map List.singleton |> Maybe.withDefault []
    in
    exercisesToDo attempt
        |> List.map (\( exercise, itsSets ) -> ( exercise, changesFor exercises exercise itsSets attempt.block ++ chosen exercise |> Distinct.by identity ))
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


changesFor : List Exercise -> Exercise -> List Set -> Block -> List Change
changesFor exercises exercise itsSets block =
    List.concat
        [ if List.any Set.isWeighed itsSets then
            [ Lighter ]

          else
            []
        , toSmallerTargets itsSets |> Maybe.map List.singleton |> Maybe.withDefault []
        , List.map scaling exercise.scalings
        , substitutesFor (\id -> ById.find id exercises) block exercise
        ]


substitutesFor : (ExerciseId -> Maybe Exercise) -> Block -> Exercise -> List Change
substitutesFor findExercise block exercise =
    let
        itsSets : List Set
        itsSets =
            Prescription.allSets block.prescription |> List.filter (Set.hasOption exercise.id)

        isOptionBeside : Exercise -> Bool
        isOptionBeside { id } =
            List.all (Set.hasOption id) itsSets

        toChange : ( Float, Exercise ) -> Change
        toChange ( timesAsMuch, substitute ) =
            if List.all (\set -> (Set.withSubstitute timesAsMuch substitute set).target == set.target) itsSets then
                SubstituteWith 1 substitute

            else
                SubstituteWith timesAsMuch substitute
    in
    Exercise.substitutesBy findExercise exercise
        |> List.filter (Tuple.second >> isOptionBeside >> not)
        |> List.map toChange


substituteIn : Change -> Maybe Exercise
substituteIn change =
    case change of
        Lighter ->
            Nothing

        Scale _ ->
            Nothing

        ScaleTo _ ->
            Nothing

        SubstituteWith _ exercise ->
            Just exercise


changeName : Change -> String
changeName change =
    case change of
        Lighter ->
            Sentence.capitalized lighter

        Scale how ->
            Sentence.capitalized how

        ScaleTo targets ->
            Prescription.inTurn (NonEmpty.toList targets)
                ++ (if NonEmpty.toList targets |> List.all Set.isReps then
                        " reps"

                    else
                        ""
                   )

        SubstituteWith timesAsMuch exercise ->
            Exercise.substituteName ( timesAsMuch, exercise )


changesInWords : Attempt -> List String
changesInWords attempt =
    let
        describe : ( Exercise, List Set ) -> Change -> String
        describe ( { name }, itsSets ) change =
            case change of
                Lighter ->
                    name :: (List.filterMap .load itsSets |> List.map Set.loadName |> Distinct.by identity) ++ [ lighter ] |> String.join ", "

                Scale how ->
                    name ++ ", " ++ how

                ScaleTo _ ->
                    name ++ ", " ++ Prescription.inTurn (List.map .target itsSets) ++ " → " ++ Prescription.inTurn (List.map (Set.withSmallerTarget >> .target) itsSets)

                SubstituteWith _ _ ->
                    name ++ " → " ++ changeName change
    in
    exercisesToDo attempt
        |> List.filterMap (\( exercise, itsSets ) -> chosenFor exercise attempt.changes |> Maybe.map (describe ( exercise, itsSets )))


rating : Attempt -> Rating
rating { changes } =
    if List.isEmpty changes then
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
