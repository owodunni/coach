module Workouts.WithSubstitutes exposing (find, has, versions)

{-| A block with substitutes in place of some of its exercises.
-}

import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


type alias Replacement =
    { exercise : Exercise, timesAsMuch : Float, substitute : Exercise }


versions : { library | exercises : List Exercise, blocks : List Block } -> List String -> Block -> List Block
versions library equipment block =
    let
        sets : List Set
        sets =
            Prescription.allSets block.prescription
    in
    case exercisesIn (List.filter (Set.canBeDoneWith equipment >> not) sets) of
        [] ->
            block :: (exercisesIn sets |> List.concatMap (replacementsFor library block) |> List.map (List.singleton >> replaceIn library.blocks block))

        unequipped ->
            everyCombination (List.map (replacementsFor library block) unequipped)
                |> List.filter (\choice -> List.length (Distinct.by (.substitute >> .id) choice) == List.length choice)
                |> List.map (replaceIn library.blocks block)


{-| Its id says which block it is, and what replaces what.
-}
find : String -> { library | exercises : List Exercise, blocks : List Block } -> Maybe Block
find id library =
    let
        named : List Block -> Maybe Block
        named =
            List.filter (\block -> block.id == id) >> List.head

        version : Block -> Block
        version block =
            exercisesIn (Prescription.allSets block.prescription)
                |> List.concatMap (replacementsFor library block)
                |> List.filter (\replacement -> List.member (replacementId replacement) (String.split separator id))
                |> replaceIn library.blocks block
    in
    case named library.blocks of
        Just block ->
            Just block

        Nothing ->
            library.blocks
                |> List.filter (\block -> String.startsWith (block.id ++ separator) id)
                |> List.map version
                |> named


replacementsFor : { library | exercises : List Exercise } -> Block -> Exercise -> List Replacement
replacementsFor library block exercise =
    Exercise.substitutes library.exercises exercise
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


replaceIn : List Block -> Block -> List Replacement -> Block
replaceIn blocks block replacements =
    let
        prescription : Prescription
        prescription =
            Prescription.mapSets (\set -> List.foldl replaceInSet set replacements) block.prescription

        substitutes : List Exercise
        substitutes =
            List.map .substitute replacements

        lostItsPoint : Block -> Bool
        lostItsPoint other =
            practises (List.map .exercise replacements) other && not (practises (exercisesIn (Prescription.allSets prescription)) other)
    in
    { block
        | id = String.join separator (block.id :: List.map replacementId replacements)
        , name = block.name ++ " with " ++ String.join " and " (List.map (.name >> String.toLower) substitutes)
        , prescription = prescription
        , pairings =
            blocks
                |> List.filter (\other -> practises substitutes other || (Block.arePaired block other && not (lostItsPoint other)))
                |> List.map .id
    }


replacementId : Replacement -> String
replacementId { exercise, substitute } =
    exercise.id ++ "--" ++ substitute.id


replaceInSet : Replacement -> Set -> Set
replaceInSet { exercise, timesAsMuch, substitute } set =
    if Set.onlyExercise set == Just exercise then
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


has : Block -> Bool
has { id } =
    String.contains separator id
