module Workouts.Attempt exposing (Attempt, Change(..), Rating(..), changeName, changeableExercises, chosenFor, pickableOptions, prescriptionToDo, rating, ratingName, start)

import Distinct
import Exercises.Exercise as Exercise exposing (Exercise, Substitute(..))
import NonEmpty exposing (NonEmpty)
import Sentence
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


type alias Attempt =
    { block : Block
    , picks : List ( NonEmpty Exercise, Exercise )
    , changes : List ( Exercise, Change )
    }


type Change
    = Scale String
    | SubstituteWith Substitute


type Rating
    = Rx
    | Scaled


{-| Only takes what the block offers: it may have changed since you chose.
-}
start : { option : NonEmpty Exercise -> Maybe Exercise, change : Exercise -> Maybe Change } -> Block -> Attempt
start chosen block =
    let
        picks : List ( NonEmpty Exercise, Exercise )
        picks =
            pickableOptions block
                |> List.map (\options -> ( options, NonEmpty.toList options ))
                |> keepOffered chosen.option

        withPicks : Attempt
        withPicks =
            { block = block, picks = picks, changes = [] }
    in
    { withPicks | changes = changeableExercises withPicks |> keepOffered chosen.change }


keepOffered : (what -> Maybe choice) -> List ( what, List choice ) -> List ( what, choice )
keepOffered chosen =
    List.filterMap
        (\( what, offered ) ->
            offered
                |> List.filter (\choice -> chosen what == Just choice)
                |> List.head
                |> Maybe.map (Tuple.pair what)
        )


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
    Prescription.mapSets
        (\set ->
            Set.onlyExercise set
                |> Maybe.andThen (\exercise -> chosenFor exercise attempt.changes)
                |> Maybe.map (\change -> apply change set)
                |> Maybe.withDefault set
        )
        (prescriptionWithPicks attempt)


apply : Change -> Set -> Set
apply change set =
    case change of
        Scale how ->
            { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }

        SubstituteWith (Substitute timesAsMuch exercise) ->
            -- A load for one exercise says nothing about another.
            { set | options = ( exercise, [] ), target = Set.timesAsMuch timesAsMuch set.target, load = Nothing }


{-| Not those that you still have to pick from.
-}
changeableExercises : Attempt -> List ( Exercise, List Change )
changeableExercises attempt =
    let
        sets : List Set
        sets =
            Prescription.allSets (prescriptionWithPicks attempt)
    in
    sets
        |> List.filterMap Set.onlyExercise
        |> Distinct.byId
        |> List.map (\exercise -> ( exercise, changesFor exercise sets attempt.block ))
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


changesFor : Exercise -> List Set -> Block -> List Change
changesFor exercise sets block =
    List.concat
        [ if List.any (\set -> Set.onlyExercise set == Just exercise && Set.isWeighed set) sets then
            [ Scale "lighter" ]

          else
            []
        , List.map Scale exercise.scalings
        , exercise.substitutes |> List.filter (\(Substitute _ substitute) -> not (isOptionBeside exercise block substitute)) |> List.map SubstituteWith
        ]


isOptionBeside : Exercise -> Block -> Exercise -> Bool
isOptionBeside exercise { prescription } { id } =
    Prescription.allSets prescription
        |> List.filter (Set.hasOption exercise.id)
        |> List.all (Set.hasOption id)


changeName : Change -> String
changeName change =
    case change of
        Scale how ->
            Sentence.capitalized how

        SubstituteWith substitute ->
            Exercise.substituteName substitute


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
