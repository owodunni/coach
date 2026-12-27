module Workouts.Workout exposing (Changes, Remix, Workout, allSources, arrange, blocksToDo, changes, changesIn, company, countName, describeWithNeeds, equipment, exercises, insert, original, sets, timeNeeded, totalSeconds, uses)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Source as Source exposing (Source)
import Exercises.Video exposing (Video)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Attempt as Attempt exposing (Change)
import Workouts.Block as Block exposing (Block, Company(..), Kind(..))
import Workouts.Prescription as Prescription
import Workouts.Set exposing (Set)


{-| `arrange` makes the list of blocks.
-}
type alias Workout =
    { id : String
    , name : String
    , blocks : NonEmpty Block
    , video : Maybe Video
    , sources : List Source
    , remix : Maybe Remix
    }


{-| The original keeps its name for when it is gone. A change is for the block with that number, counted from
zero: a workout can have the same block twice.
-}
type alias Remix =
    { original : { id : String, name : String }
    , changes : Changes
    }


type alias Changes =
    List ( Int, ( Exercise, Change ) )


original : Workout -> { id : String, name : String }
original { id, name, remix } =
    remix |> Maybe.map .original |> Maybe.withDefault { id = id, name = name }


changes : Workout -> Changes
changes { remix } =
    remix |> Maybe.map .changes |> Maybe.withDefault []


{-| Says what is wrong when the blocks cannot be a workout in this order.
-}
arrange : List Block -> Result String (NonEmpty Block)
arrange blocks =
    let
        places : List Int
        places =
            List.map place blocks
    in
    if places /= List.sort places then
        Err "In a workout, warm-ups come first and cool-downs come last."

    else
        case ( NonEmpty.fromList blocks, blocks |> List.filter (.kind >> (/=) CoolDown) |> List.reverse |> List.head |> Maybe.map Block.isMain ) of
            ( Just arranged, Just True ) ->
                Ok arranged

            _ ->
                Err "A workout ends with a main block, strength or a metcon. Only cool-downs can come after it."


place : Block -> Int
place { kind } =
    case kind of
        WarmUp ->
            1

        SkillBlock ->
            2

        Main _ ->
            2

        CoolDown ->
            3


{-| Puts a block where it belongs, and a skill block before what it goes well with.
-}
insert : Block -> List Block -> List Block
insert block blocks =
    let
        isPaired : Block -> Bool
        isPaired other =
            Block.isMain other && Block.arePaired block other
    in
    if block.kind /= SkillBlock then
        insertBefore (\other -> place other > place block) block blocks

    else if List.any isPaired blocks then
        insertBefore isPaired block blocks

    else
        insertBefore (\other -> Block.isMain other || other.kind == CoolDown) block blocks


insertBefore : (Block -> Bool) -> Block -> List Block -> List Block
insertBefore isPlace block blocks =
    let
        index : Int
        index =
            blocks
                |> List.indexedMap Tuple.pair
                |> List.filter (Tuple.second >> isPlace)
                |> List.head
                |> Maybe.map Tuple.first
                |> Maybe.withDefault (List.length blocks)
    in
    List.take index blocks ++ block :: List.drop index blocks


totalSeconds : Workout -> Int
totalSeconds { blocks } =
    NonEmpty.toList blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum


exercises : Workout -> List Exercise
exercises =
    sets >> List.concatMap (.options >> NonEmpty.toList)


sets : Workout -> List Set
sets workout =
    NonEmpty.toList (blocksToDo workout) |> List.concatMap (.prescription >> Prescription.allSets)


blocksToDo : Workout -> NonEmpty Block
blocksToDo workout =
    if workout.remix == Nothing then
        workout.blocks

    else
        NonEmpty.indexedMap (\number block -> { block | prescription = Attempt.start (always Nothing) (changesIn number workout) block |> Attempt.prescriptionToDo }) workout.blocks


changesIn : Int -> Workout -> List ( Exercise, Change )
changesIn number =
    changes >> List.filter (Tuple.first >> (==) number) >> List.map Tuple.second


uses : Exercise -> Workout -> Bool
uses { id } workout =
    exercises workout |> List.any (\used -> used.id == id)


{-| Of every option, though you need only one of them.
-}
equipment : Workout -> List Equipment
equipment =
    exercises >> List.concatMap .equipment >> Distinct.byId


allSources : Workout -> List Source
allSources { blocks, sources } =
    sources ++ List.concatMap .sources (NonEmpty.toList blocks) |> Distinct.by (.address >> Source.href)


{-| One block for partners is enough to need one.
-}
company : Workout -> Company
company { blocks } =
    if NonEmpty.toList blocks |> List.any (.company >> (==) WithPartner) then
        WithPartner

    else
        Solo


timeNeeded : Workout -> String
timeNeeded =
    totalSeconds >> Format.timeNeeded


describe : Workout -> String
describe workout =
    (case workout.blocks of
        ( only, [] ) ->
            Format.describe only.prescription.format

        several ->
            NonEmpty.toList several |> List.map (.kind >> Block.kindName) |> String.join ", "
    )
        ++ " · "
        ++ timeNeeded workout


describeWithNeeds : Workout -> String
describeWithNeeds workout =
    describe workout
        :: Block.needs { sets = sets workout, company = company workout }
        |> String.join " · "


countName : Int -> String
countName count =
    case count of
        0 ->
            "No workouts"

        1 ->
            "1 workout"

        _ ->
            String.fromInt count ++ " workouts"
