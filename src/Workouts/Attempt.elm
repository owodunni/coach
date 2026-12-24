module Workouts.Attempt exposing (Attempt, Change(..), Rating(..), changeName, changeableExercises, prescriptionWithChanges, rating, ratingName, start, toPickFrom)

import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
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
    | SubstituteWith Exercise


type Rating
    = Rx
    | Scaled


{-| Only takes what the block offers: it may have changed since you chose.
-}
start : { option : NonEmpty Exercise -> Maybe Exercise, change : Exercise -> Maybe Change } -> Block -> Attempt
start chosen block =
    let
        withPicks : Attempt
        withPicks =
            { block = block
            , picks =
                toPickFrom block
                    |> List.filterMap
                        (\options ->
                            chosen.option options
                                |> Maybe.andThen (\{ id } -> NonEmpty.toList options |> List.filter (\option -> option.id == id) |> List.head)
                                |> Maybe.map (Tuple.pair options)
                        )
            , changes = []
            }
    in
    { withPicks
        | changes =
            changeableExercises withPicks
                |> List.filterMap
                    (\( exercise, offered ) ->
                        case chosen.change exercise of
                            Just change ->
                                if List.member change offered then
                                    Just ( exercise, change )

                                else
                                    Nothing

                            Nothing ->
                                Nothing
                    )
    }


{-| The options of each set that has more than one, once.
-}
toPickFrom : Block -> List (NonEmpty Exercise)
toPickFrom { prescription } =
    Prescription.allSets prescription
        |> List.map .options
        |> List.filter (Tuple.second >> List.isEmpty >> not)
        |> List.foldr (\options others -> options :: List.filter (areSame options >> not) others) []


areSame : NonEmpty Exercise -> NonEmpty Exercise -> Bool
areSame one other =
    NonEmpty.map .id one == NonEmpty.map .id other


prescriptionWithPicks : Attempt -> Prescription
prescriptionWithPicks { block, picks } =
    let
        pick : Set -> Set
        pick set =
            picks
                |> List.filter (Tuple.first >> areSame set.options)
                |> List.head
                |> Maybe.map (\( _, picked ) -> { set | options = ( picked, [] ) })
                |> Maybe.withDefault set
    in
    Prescription.mapSets pick block.prescription


prescriptionWithChanges : Attempt -> Prescription
prescriptionWithChanges attempt =
    let
        changeSet : Set -> Set
        changeSet set =
            case set.options of
                ( only, [] ) ->
                    attempt.changes
                        |> List.filter (\( exercise, _ ) -> exercise.id == only.id)
                        |> List.head
                        |> Maybe.map (\( _, change ) -> apply change set)
                        |> Maybe.withDefault set

                _ ->
                    set
    in
    Prescription.mapSets changeSet (prescriptionWithPicks attempt)


apply : Change -> Set -> Set
apply change set =
    case change of
        Scale how ->
            { set | note = [ set.note, Just how ] |> List.filterMap identity |> String.join ", " |> Just }

        SubstituteWith exercise ->
            -- A load for one exercise says nothing about another.
            { set | options = ( exercise, [] ), load = Nothing }


{-| Not those that you still have to pick from.
-}
changeableExercises : Attempt -> List ( Exercise, List Change )
changeableExercises attempt =
    let
        sets : List Set
        sets =
            Prescription.allSets (prescriptionWithPicks attempt) |> List.filter (.options >> Tuple.second >> List.isEmpty)
    in
    sets
        |> List.map (.options >> Tuple.first)
        |> Distinct.byId
        |> List.map (\exercise -> ( exercise, changesFor exercise sets |> List.filter (isOption attempt.block exercise >> not) ))
        |> List.filter (\( _, changes ) -> not (List.isEmpty changes))


changesFor : Exercise -> List Set -> List Change
changesFor exercise sets =
    List.concat
        [ if List.any (\set -> Set.hasOption exercise.id set && Set.isWeighed set) sets then
            [ Scale "lighter" ]

          else
            []
        , List.map Scale exercise.scalings
        , List.map SubstituteWith (Exercise.substitutes exercise)
        ]


{-| Taking what every set with the exercise offers beside it is no change.
-}
isOption : Block -> Exercise -> Change -> Bool
isOption { prescription } exercise change =
    case change of
        Scale _ ->
            False

        SubstituteWith { id } ->
            Prescription.allSets prescription
                |> List.filter (Set.hasOption exercise.id)
                |> List.all (Set.hasOption id)


changeName : Change -> String
changeName change =
    case change of
        Scale how ->
            Sentence.capitalized how

        SubstituteWith exercise ->
            exercise.name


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
