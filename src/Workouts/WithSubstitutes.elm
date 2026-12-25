module Workouts.WithSubstitutes exposing (has, versions)

{-| A block with substitutes in place of some of its exercises. It is in no library.
-}

import Distinct
import Exercises.Exercise as Exercise exposing (Exercise)
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.Prescription as Prescription
import Workouts.Set as Set exposing (Set)


type alias Replacement =
    { exercise : Exercise, timesAsMuch : Float, substitute : Exercise }


{-| The block as it is, and with a substitute for any one of its exercises. When you lack the equipment
for some of them, those must all have one.
-}
versions : { library | exercises : List Exercise, blocks : List Block } -> List String -> Block -> List Block
versions library equipment block =
    let
        exercises : List Exercise
        exercises =
            exercisesIn block

        replacementsFor : Exercise -> List Replacement
        replacementsFor exercise =
            Exercise.substitutes library.exercises exercise
                |> List.filter (\( _, { id } ) -> not (Block.uses id block))
                |> List.map (\( timesAsMuch, substitute ) -> { exercise = exercise, timesAsMuch = timesAsMuch, substitute = substitute })

        choices : List (List Replacement)
        choices =
            case List.filter (.equipment >> List.all (\{ id } -> List.member id equipment) >> not) exercises of
                [] ->
                    [] :: List.map List.singleton (List.concatMap replacementsFor exercises)

                impossible ->
                    everyCombination (List.map replacementsFor impossible)
    in
    choices
        |> List.filter (\choice -> List.length (Distinct.by (.substitute >> .id) choice) == List.length choice)
        |> List.map (replaceIn library.blocks block)
        |> List.filter (.prescription >> Prescription.allSets >> List.all (Set.canBeDoneWith equipment))


everyCombination : List (List a) -> List (List a)
everyCombination =
    List.foldr (\options others -> List.concatMap (\option -> List.map ((::) option) others) options) [ [] ]


{-| Not those that you pick from: they have a choice already.
-}
exercisesIn : Block -> List Exercise
exercisesIn { prescription } =
    Prescription.allSets prescription |> List.filterMap Set.onlyExercise |> Distinct.byId


replaceIn : List Block -> Block -> List Replacement -> Block
replaceIn blocks block replacements =
    if List.isEmpty replacements then
        block

    else
        let
            changed : Block
            changed =
                { block
                    | id = String.join separator (block.id :: List.concatMap (\{ exercise, substitute } -> [ exercise.id, substitute.id ]) replacements)
                    , name = block.name ++ " with " ++ String.join " and " (List.map (.substitute >> .name >> String.toLower) replacements)
                    , prescription = Prescription.mapSets (\set -> List.foldl replaceInSet set replacements) block.prescription
                }
        in
        { changed | pairings = pairingsAfter blocks block (exercisesIn changed) replacements }


replaceInSet : Replacement -> Set -> Set
replaceInSet { exercise, timesAsMuch, substitute } set =
    if Maybe.map .id (Set.onlyExercise set) == Just exercise.id then
        Set.withSubstitute timesAsMuch substitute set

    else
        set


{-| A skill block for an exercise that is gone makes way for those that practise its substitute.
-}
pairingsAfter : List Block -> Block -> List Exercise -> List Replacement -> List String
pairingsAfter blocks block remaining replacements =
    let
        practice : List Exercise -> List String
        practice exercises =
            List.filter (practises exercises) blocks |> List.map .id

        practiceForRemaining : List String
        practiceForRemaining =
            practice remaining

        lostItsPoint : String -> Bool
        lostItsPoint id =
            List.member id (practice (List.map .exercise replacements)) && not (List.member id practiceForRemaining)
    in
    List.filter (lostItsPoint >> not) (Block.allPairings blocks block)
        ++ practice (List.map .substitute replacements)
        |> Distinct.by identity


practises : List Exercise -> Block -> Bool
practises exercises block =
    block.kind == SkillBlock && List.any (\{ id } -> List.any (Exercise.needs id) exercises) (exercisesIn block)


{-| No other id has one.
-}
separator : String
separator =
    "~"


has : Block -> Bool
has { id } =
    String.contains separator id
