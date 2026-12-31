module Workouts.WithSubstitutes exposing (Index, Paired, Replaceable, Replacement, Versions, areFewEnough, canJoin, find, indexed, isOf, version, versions)

{-| A block with substitutes in place of some of its exercises.
-}

import ById exposing (ById)
import Dict
import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import Id exposing (BlockId, ExerciseId)
import NonEmpty
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockId as BlockId exposing (Replaced)
import Workouts.NameAfterChanges as NameAfterChanges
import Workouts.Pairings as Pairings exposing (BlocksByPlace, Pairings)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Possible, Set)


type alias Replacement =
    { exercise : Exercise, timesAsMuch : Float, substitute : Exercise }


{-| With substitutes for more exercises, a workout is no longer the one that was prescribed.
-}
areFewEnough : List ExerciseId -> Bool
areFewEnough replaced =
    List.length (Distinct.by identity replaced) <= 2


{-| One without substitutes always can, also when a workout that you starred has too many already.
-}
canJoin : List ExerciseId -> Block -> Bool
canJoin replacedBefore { id } =
    let
        replaced : List ExerciseId
        replaced =
            BlockId.replacedIn id
    in
    List.isEmpty replaced || areFewEnough (replaced ++ replacedBefore)


type Index
    = Index { exercises : ById Id.Exercise Exercise, pairings : Pairings, practice : ById Id.Exercise BlocksByPlace }


indexed : { library | exercises : List Exercise, blocks : List Block } -> Index
indexed { exercises, blocks } =
    Index
        { exercises = ById.from exercises
        , pairings = Pairings.among blocks
        , practice =
            Pairings.group
                (\{ kind, prescription } ->
                    if kind == SkillBlock then
                        exercisesIn (Prescription.allSets prescription) |> List.map .id

                    else
                        []
                )
                blocks
        }


type alias Paired =
    { block : Block, pairedPlaces : List Int }


{-| What tells which versions of a block are possible for you, without making them.
-}
type alias Versions =
    { block : Block, paired : BlocksByPlace, replaceable : List Replaceable, setsWithOptions : List Set }


type alias Replaceable =
    { exercise : Exercise, replacements : List Replacement }


{-| Strength is about its exercise and its load, and a substitute would lose both.
-}
versions : Index -> Block -> Versions
versions (Index { exercises, pairings }) block =
    let
        sets : List Set
        sets =
            Prescription.allSets block.prescription

        replacements : Exercise -> List Replacement
        replacements =
            if block.kind /= Main Strength then
                replacementsFor (\id -> ById.get id exercises) block

            else
                always []
    in
    { block = block
    , paired = Pairings.with block pairings
    , replaceable = exercisesIn sets |> List.map (\exercise -> { exercise = exercise, replacements = replacements exercise })
    , setsWithOptions = List.filter (\set -> Set.onlyExercise set == Nothing) sets
    }


{-| One of the versions that are possible for you: the number says which. Only a metcon has them for variety, or when you lack
the equipment. Another block has one only for what you avoid.
-}
version : Index -> { possible : Possible, number : Int } -> Versions -> Maybe Paired
version index { possible, number } { block, paired, replaceable, setsWithOptions } =
    if
        Prescription.isPossible possible { format = block.prescription.format, rounds = ( setsWithOptions, [] ) }
            && (block.kind == Main Metcon || List.all (.exercise >> Set.hasEquipmentFor possible.equipment) replaceable)
    then
        replacementsOfEach { possible = possible, forVariety = block.kind == Main Metcon } replaceable
            |> NonEmpty.fromList
            |> Maybe.map (NonEmpty.getCycling number >> replaceWith index block paired)

    else
        Nothing


{-| What each version replaces. When you can do the block as it is, one of them replaces nothing.
-}
replacementsOfEach : { possible : Possible, forVariety : Bool } -> List Replaceable -> List (List Replacement)
replacementsOfEach { possible, forVariety } replaceable =
    let
        possibleOf : Replaceable -> List Replacement
        possibleOf { replacements } =
            List.filter (.substitute >> Set.isPossible possible) replacements
    in
    case List.filter (.exercise >> Set.isPossible possible >> not) replaceable of
        [] ->
            if forVariety then
                [] :: (List.concatMap possibleOf replaceable |> List.map List.singleton)

            else
                [ [] ]

        impossible ->
            if areFewEnough (List.map (.exercise >> .id) impossible) then
                everyCombination (List.map possibleOf impossible)
                    |> List.filter (\choice -> List.length (Distinct.by (.substitute >> .id) choice) == List.length choice)

            else
                []


replaceWith : Index -> Block -> BlocksByPlace -> List Replacement -> Paired
replaceWith (Index index) block before replacements =
    if List.isEmpty replacements then
        { block = block, pairedPlaces = Dict.keys before }

    else
        let
            practice : BlocksByPlace
            practice =
                List.map .substitute replacements
                    |> Exercise.withAllSkills
                    |> List.filterMap (\{ id } -> ById.get id index.practice)
                    |> List.foldl Dict.union Dict.empty
        in
        replaceIn block replacements { practice = practice, before = before }


find : BlockId -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Block
find id library =
    let
        replacedIn : Block -> List Replaced -> Block
        replacedIn block replaced =
            if List.isEmpty replaced then
                block

            else
                exercisesIn (Prescription.allSets block.prescription)
                    |> List.concatMap (replacementsFor (\exercise -> ById.find exercise library.exercises) block)
                    |> List.filter (\replacement -> List.member (toReplaced replacement) replaced)
                    |> replaceAmong library.blocks block
    in
    BlockId.read id
        |> Maybe.andThen (\read -> ById.find read.block library.blocks |> Maybe.map (\block -> replacedIn block read.replaced))
        |> Maybe.andThen (List.singleton >> ById.find id)


replacementsFor : (ExerciseId -> Maybe Exercise) -> Block -> Exercise -> List Replacement
replacementsFor findExercise block exercise =
    Exercise.substitutesBy findExercise exercise
        |> List.filter (\( _, { id } ) -> not (Block.uses id block))
        |> List.map (\( timesAsMuch, substitute ) -> { exercise = exercise, timesAsMuch = timesAsMuch, substitute = substitute })


everyCombination : List (List a) -> List (List a)
everyCombination =
    List.foldr (\options others -> List.concatMap (\option -> List.map ((::) option) others) options) [ [] ]


{-| Not those that you pick from: they have a choice already.
-}
exercisesIn : List Set -> List Exercise
exercisesIn =
    List.filterMap Set.onlyExercise >> Distinct.byId


replaceAmong : List Block -> Block -> List Replacement -> Block
replaceAmong blocks block replacements =
    let
        among : (Block -> Bool) -> BlocksByPlace
        among isPaired =
            List.indexedMap Tuple.pair blocks |> List.filter (Tuple.second >> isPaired) |> Dict.fromList
    in
    replaceIn block replacements { practice = among (practises (List.map .substitute replacements)), before = among (Block.arePaired block) }
        |> .block


{-| Practice for an exercise has lost its point when that is replaced.
-}
staysPaired : Block -> List Replacement -> Block -> Bool
staysPaired block replacements other =
    not (practises (List.map .exercise replacements) other)
        || practises (exercisesIn (Prescription.allSets (replaceInPrescription replacements block.prescription))) other


{-| It goes well with practice for the substitutes, and with what it went well with before, unless that has lost its point.
-}
replaceIn : Block -> List Replacement -> { practice : BlocksByPlace, before : BlocksByPlace } -> Paired
replaceIn block replacements { practice, before } =
    let
        pairedWith : BlocksByPlace
        pairedWith =
            Dict.union practice (Dict.filter (\_ -> staysPaired block replacements) before)

        { name, others } =
            NameAfterChanges.replaceIn block.name replacements
    in
    { block =
        { block
            | id = BlockId.withSubstitutes (List.map toReplaced replacements) block.id
            , name = NameAfterChanges.with (List.map (.substitute >> .name >> String.toLower) others) name
            , prescription = replaceInPrescription replacements block.prescription
            , pairings = Dict.values pairedWith |> List.map .id
        }
    , pairedPlaces = Dict.keys pairedWith
    }


replaceInPrescription : List Replacement -> Prescription -> Prescription
replaceInPrescription replacements =
    Prescription.mapSets (\set -> List.foldl replaceInSet set replacements)


toReplaced : Replacement -> Replaced
toReplaced { exercise, substitute } =
    { exercise = exercise.id, substitute = substitute.id }


replaceInSet : Replacement -> Set -> Set
replaceInSet { exercise, timesAsMuch, substitute } set =
    if Maybe.map .id (Set.onlyExercise set) == Just exercise.id then
        Set.withSubstitute timesAsMuch substitute set

    else
        set


practises : List Exercise -> Block -> Bool
practises exercises { kind, prescription } =
    kind == SkillBlock && List.any (\{ id } -> List.any (Exercise.needs id) exercises) (exercisesIn (Prescription.allSets prescription))


isOf : BlockId -> Block -> Bool
isOf blockId { id } =
    BlockId.isVersionOf blockId id
