module Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..), allCompanies, allKinds, arePaired, companyName, describeWithNeeds, describeWork, equipmentNames, isMain, isMainKind, kindName, needs, unnamed, uses)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Source exposing (Source)
import Exercises.Video exposing (Video)
import Id exposing (BlockId, ExerciseId)
import NonEmpty
import Timer.Format as Format
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)
import Workouts.Style as Style exposing (Style)


{-| The pairings are the ids of other blocks. Only the style of a main block counts.
-}
type alias Block =
    { id : BlockId
    , name : String
    , kind : Kind
    , style : Style
    , company : Company
    , prescription : Prescription
    , goal : Maybe String
    , pairings : List BlockId
    , video : Maybe Video
    , sources : List Source
    }


type Kind
    = WarmUp
    | SkillBlock
    | Main MainKind
    | CoolDown


type MainKind
    = Strength
    | Metcon
    | Flow


type Company
    = Solo
    | WithPartner


{-| For an example that nobody looks up.
-}
unnamed : Kind -> Prescription -> Block
unnamed kind prescription =
    { id = Id.fromString "", name = kindName kind, kind = kind, style = Style.CrossFit, company = Solo, prescription = prescription, goal = Nothing, pairings = [], video = Nothing, sources = [] }


isMain : Block -> Bool
isMain =
    .kind >> isMainKind


isMainKind : Kind -> Bool
isMainKind kind =
    case kind of
        Main _ ->
            True

        WarmUp ->
            False

        SkillBlock ->
            False

        CoolDown ->
            False


{-| It is enough that one of them says so.
-}
arePaired : Block -> Block -> Bool
arePaired one other =
    List.member other.id one.pairings || List.member one.id other.pairings


{-| Where a set has options that need different equipment, it says so: "Rowing machine or SkiErg".
-}
equipmentNames : List Prescription -> List String
equipmentNames prescriptions =
    let
        sets : List Set
        sets =
            List.concatMap Prescription.allSets prescriptions

        always : List Equipment
        always =
            List.concatMap (.format >> Format.equipment) prescriptions
                ++ (sets |> List.filterMap Set.onlyExercise |> List.concatMap .equipment)
                |> Distinct.byId

        besides : Exercise -> String
        besides { equipment } =
            equipment
                |> List.filter (\item -> not (List.member item always))
                |> List.map .name
                |> String.join " and "
    in
    List.map .name always
        ++ (sets
                |> List.filter (Set.canBeDoneWith (List.map .id always) >> not)
                |> List.map (.options >> NonEmpty.toList >> List.map besides >> Distinct.by identity >> String.join " or ")
                |> Distinct.by identity
           )


uses : ExerciseId -> Block -> Bool
uses exerciseId { prescription } =
    Prescription.exercises prescription |> List.any (.id >> (==) exerciseId)


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"


{-| What there has to be before you can do it.
-}
needs : { prescriptions : List Prescription, company : Company } -> List String
needs needed =
    equipmentNames needed.prescriptions
        ++ (case needed.company of
                Solo ->
                    []

                WithPartner ->
                    [ companyName needed.company ]
           )


describeWithNeeds : Block -> String
describeWithNeeds block =
    kindName block.kind ++ " · " ++ describeWork block


describeWork : Block -> String
describeWork block =
    Format.describe block.prescription.format
        :: needs { prescriptions = [ block.prescription ], company = block.company }
        |> String.join " · "


allCompanies : List Company
allCompanies =
    [ Solo, WithPartner ]


allMainKinds : List MainKind
allMainKinds =
    [ Strength, Metcon, Flow ]


allKinds : List Kind
allKinds =
    [ WarmUp, SkillBlock ] ++ List.map Main allMainKinds ++ [ CoolDown ]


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

        Main Flow ->
            "Flow"

        CoolDown ->
            "Cool-down"
