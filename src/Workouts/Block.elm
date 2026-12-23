module Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..), arePaired, companyName, describe, describeWithNeeds, equipment, isMain, kindName, needs, unnamed)

import Exercises.Equipment as Equipment exposing (Equipment)
import Timer.Format as Format
import Workouts.Prescription as Prescription exposing (Prescription)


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


equipment : Block -> List Equipment
equipment { prescription } =
    let
        needed : List Equipment
        needed =
            Prescription.allSets prescription |> List.concatMap (.exercise >> .equipment)
    in
    Equipment.all |> List.filter (\item -> List.member item needed)


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"


{-| What there has to be before you can do it.
-}
needs : { equipment : List Equipment, company : Company } -> List String
needs needed =
    List.map Equipment.name needed.equipment
        ++ (case needed.company of
                Solo ->
                    []

                WithPartner ->
                    [ companyName needed.company ]
           )


describeWithNeeds : Block -> String
describeWithNeeds block =
    describe block
        :: needs { equipment = equipment block, company = block.company }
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
