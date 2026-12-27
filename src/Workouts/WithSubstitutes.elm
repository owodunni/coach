module Workouts.WithSubstitutes exposing (Index, Paired, Replaceable, Replacement, Versions, find, indexed, isOf, version, versions)

{-| A block with substitutes in place of some of its exercises.
-}

import ById
import Dict exposing (Dict)
import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Pairings as Pairings exposing (BlocksByPlace, Pairings)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


type alias Replacement =
    { exercise : Exercise, timesAsMuch : Float, substitute : Exercise }


type Index
    = Index { exercises : Dict String Exercise, pairings : Pairings, practice : Dict String BlocksByPlace }


indexed : { library | exercises : List Exercise, blocks : List Block } -> Index
indexed { exercises, blocks } =
    Index
        { exercises = ById.toDict exercises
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


{-| What tells which versions of a block you have the equipment for, without making them.
-}
type alias Versions =
    { block : Block, paired : BlocksByPlace, replaceable : List Replaceable, setsWithOptions : List Set }


type alias Replaceable =
    { exercise : Exercise, replacements : List Replacement }


{-| Only a metcon has more than one. Strength is about its exercise and its load, and a substitute would lose both.
-}
versions : Index -> Block -> Versions
versions (Index { exercises, pairings }) block =
    let
        sets : List Set
        sets =
            Prescription.allSets block.prescription

        replacements : Exercise -> List Replacement
        replacements =
            if block.kind == Main Metcon then
                replacementsFor (\id -> Dict.get id exercises) block

            else
                always []
    in
    { block = block
    , paired = Pairings.with block pairings
    , replaceable = exercisesIn sets |> List.map (\exercise -> { exercise = exercise, replacements = replacements exercise })
    , setsWithOptions = List.filter (\set -> Set.onlyExercise set == Nothing) sets
    }


{-| One of the versions that you have the equipment for: the number says which.
-}
version : Index -> { equipment : List String, number : Int } -> Versions -> Maybe Paired
version index { equipment, number } { block, paired, replaceable, setsWithOptions } =
    if Set.hasEquipmentFor equipment { equipment = Format.equipment block.prescription.format } && List.all (Set.canBeDoneWith equipment) setsWithOptions then
        replacementsOfEach equipment replaceable
            |> NonEmpty.fromList
            |> Maybe.map (NonEmpty.getCycling number >> replaceWith index block paired)

    else
        Nothing


{-| What each version replaces. When you have the equipment, one of them replaces nothing.
-}
replacementsOfEach : List String -> List Replaceable -> List (List Replacement)
replacementsOfEach equipment replaceable =
    let
        possible : Replaceable -> List Replacement
        possible { replacements } =
            List.filter (.substitute >> Set.hasEquipmentFor equipment) replacements
    in
    case List.filter (.exercise >> Set.hasEquipmentFor equipment >> not) replaceable of
        [] ->
            [] :: (List.concatMap possible replaceable |> List.map List.singleton)

        unequipped ->
            everyCombination (List.map possible unequipped)
                |> List.filter (\choice -> List.length (Distinct.by (.substitute >> .id) choice) == List.length choice)


replaceWith : Index -> Block -> BlocksByPlace -> List Replacement -> Paired
replaceWith (Index { practice }) block before replacements =
    if List.isEmpty replacements then
        { block = block, pairedPlaces = Dict.keys before }

    else
        let
            practiceFor : BlocksByPlace
            practiceFor =
                List.map .substitute replacements
                    |> Exercise.withAllSkills
                    |> List.filterMap (\{ id } -> Dict.get id practice)
                    |> List.foldl Dict.union Dict.empty

            stillPaired : BlocksByPlace
            stillPaired =
                Dict.union practiceFor (Dict.filter (\_ -> staysPaired block replacements) before)
        in
        { block = replaceIn block replacements (Dict.values stillPaired), pairedPlaces = Dict.keys stillPaired }


find : String -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Block
find id library =
    let
        ( blockId, replacementIds ) =
            NonEmpty.fromList (String.split separator id) |> Maybe.withDefault ( id, [] )

        replaced : Block -> Block
        replaced block =
            if List.isEmpty replacementIds then
                block

            else
                exercisesIn (Prescription.allSets block.prescription)
                    |> List.concatMap (replacementsFor (\exerciseId -> ById.find exerciseId library.exercises) block)
                    |> List.filter (\replacement -> List.member (replacementId replacement) replacementIds)
                    |> replaceAmong library.blocks block
    in
    ById.find blockId library.blocks
        |> Maybe.map (replaced >> List.singleton)
        |> Maybe.andThen (ById.find id)


replacementsFor : (String -> Maybe Exercise) -> Block -> Exercise -> List Replacement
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
        isPaired : Block -> Bool
        isPaired other =
            practises (List.map .substitute replacements) other || (Block.arePaired block other && staysPaired block replacements other)
    in
    replaceIn block replacements (List.filter isPaired blocks)


{-| Practice for an exercise has lost its point when that is replaced.
-}
staysPaired : Block -> List Replacement -> Block -> Bool
staysPaired block replacements other =
    not (practises (List.map .exercise replacements) other)
        || practises (exercisesIn (Prescription.allSets (replaceInPrescription replacements block.prescription))) other


replaceIn : Block -> List Replacement -> List Block -> Block
replaceIn block replacements pairedWith =
    { block
        | id = String.join separator (block.id :: List.map replacementId replacements)
        , name = block.name ++ " with " ++ String.join " and " (List.map (.substitute >> .name >> String.toLower) replacements)
        , prescription = replaceInPrescription replacements block.prescription
        , pairings = List.map .id pairedWith
    }


replaceInPrescription : List Replacement -> Prescription -> Prescription
replaceInPrescription replacements =
    Prescription.mapSets (\set -> List.foldl replaceInSet set replacements)


replacementId : Replacement -> String
replacementId { exercise, substitute } =
    exercise.id ++ "--" ++ substitute.id


replaceInSet : Replacement -> Set -> Set
replaceInSet { exercise, timesAsMuch, substitute } set =
    if Maybe.map .id (Set.onlyExercise set) == Just exercise.id then
        Set.withSubstitute timesAsMuch substitute set

    else
        set


practises : List Exercise -> Block -> Bool
practises exercises { kind, prescription } =
    kind == SkillBlock && List.any (\{ id } -> List.any (Exercise.needs id) exercises) (exercisesIn (Prescription.allSets prescription))


{-| The server allows it in no id.
-}
separator : String
separator =
    "~"


isOf : String -> Block -> Bool
isOf blockId { id } =
    id == blockId || String.startsWith (blockId ++ separator) id
