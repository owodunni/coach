module Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..), arePaired, companyName, describe, describeWithNeeds, equipmentNames, isMain, kindName, needs, unnamed)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import NonEmpty
import Timer.Format as Format
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


{-| The pairings are the ids of other blocks.
-}
type alias Block =
    { id : String
    , name : String
    , kind : Kind
    , company : Company
    , prescription : Prescription
    , pairings : List String
    }


type Kind
    = WarmUp
    | SkillBlock
    | Main MainKind


type MainKind
    = Strength
    | Metcon


type Company
    = Solo
    | WithPartner


{-| For an example that nobody looks up.
-}
unnamed : Kind -> Prescription -> Block
unnamed kind prescription =
    { id = "", name = kindName kind, kind = kind, company = Solo, prescription = prescription, pairings = [] }


isMain : Block -> Bool
isMain { kind } =
    case kind of
        Main _ ->
            True

        _ ->
            False


{-| It is enough that one of them says so.
-}
arePaired : Block -> Block -> Bool
arePaired one other =
    List.member other.id one.pairings || List.member one.id other.pairings


{-| Where a set has options that need different equipment, it says so: "Rowing machine or SkiErg".
-}
equipmentNames : List Set -> List String
equipmentNames sets =
    let
        always : List Equipment
        always =
            sets
                |> List.filter (.options >> Tuple.second >> List.isEmpty)
                |> List.concatMap (.options >> Tuple.first >> .equipment)
                |> Distinct.byId

        alwaysIds : List String
        alwaysIds =
            List.map .id always

        besides : Exercise -> String
        besides { equipment } =
            equipment
                |> List.filter (\{ id } -> not (List.member id alwaysIds))
                |> List.map .name
                |> String.join " and "
    in
    List.map .name always
        ++ (sets
                |> List.filter (Set.canBeDoneWith alwaysIds >> not)
                |> List.map (.options >> NonEmpty.toList >> List.map besides >> withoutRepeats >> String.join " or ")
                |> withoutRepeats
           )


withoutRepeats : List String -> List String
withoutRepeats =
    List.foldr (\name others -> name :: List.filter ((/=) name) others) []


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"


{-| What there has to be before you can do it.
-}
needs : { sets : List Set, company : Company } -> List String
needs needed =
    equipmentNames needed.sets
        ++ (case needed.company of
                Solo ->
                    []

                WithPartner ->
                    [ companyName needed.company ]
           )


describeWithNeeds : Block -> String
describeWithNeeds block =
    describe block
        :: needs { sets = Prescription.allSets block.prescription, company = block.company }
        |> String.join " · "


describe : Block -> String
describe { kind, prescription } =
    kindName kind ++ " · " ++ Format.describe prescription.format


kindName : Kind -> String
kindName kind =
    case kind of
        WarmUp ->
            "Warm-up"

        SkillBlock ->
            "Skill"

        Main Strength ->
            "Strength"

        Main Metcon ->
            "Metcon"
