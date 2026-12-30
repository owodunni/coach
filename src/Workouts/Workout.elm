module Workouts.Workout exposing (Changes, Original, Remix, Workout, allSources, arrange, blocksToDo, changes, changesIn, company, countName, describeWithNeeds, equipment, exercises, hasOtherBlocks, insert, mainBlocks, original, placeFor, prescriptions, style, timeNeeded, totalSeconds, uses, yourRemix)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Source as Source exposing (Source)
import Exercises.Video exposing (Video)
import Id exposing (WorkoutId)
import List.Extra as List
import Named exposing (Named)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
import Workouts.Attempt as Attempt exposing (Change)
import Workouts.Block as Block exposing (Block, Company(..), Kind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Style as Style exposing (Style)
import Workouts.WorkoutId as WorkoutId


{-| `arrange` makes the list of blocks.
-}
type alias Workout =
    { id : WorkoutId
    , name : String
    , blocks : NonEmpty Block
    , video : Maybe Video
    , sources : List Source
    , remix : Maybe Remix
    }


{-| A change is for the block with that number, counted from zero: a workout can have the same block twice.
-}
type alias Remix =
    { original : Original
    , changes : Changes
    }


{-| It keeps its name for when it is gone, and its blocks to tell which ones were added and removed.
-}
type alias Original =
    { id : WorkoutId, name : String, blocks : List (Named Id.Block) }


type alias Changes =
    List ( Int, ( Exercise, Change ) )


original : Workout -> Original
original { id, name, blocks, remix } =
    remix
        |> Maybe.map .original
        |> Maybe.withDefault { id = id, name = name, blocks = NonEmpty.toList blocks |> List.map Named.from }


{-| The id it is saved with. Substitutes that Coach put in make no remix of yours.
-}
yourRemix : Workout -> Maybe WorkoutId
yourRemix workout =
    let
        saved : WorkoutId
        saved =
            WorkoutId.asSaved workout.id
    in
    if saved == WorkoutId.asSaved (original workout).id then
        Nothing

    else
        Just saved


hasOtherBlocks : Workout -> Bool
hasOtherBlocks workout =
    List.map .id (NonEmpty.toList workout.blocks) /= List.map .id (original workout).blocks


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
        case ( NonEmpty.fromList blocks, blocks |> List.filter (.kind >> (/=) CoolDown) |> List.last |> Maybe.map Block.isMain ) of
            ( Just arranged, Just True ) ->
                Ok arranged

            _ ->
                Err "A workout ends with a main block, strength, a metcon or a flow. Only cool-downs can come after it."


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
        number : Int
        number =
            placeFor block blocks
    in
    List.take number blocks ++ block :: List.drop number blocks


placeFor : Block -> List Block -> Int
placeFor block blocks =
    let
        isPaired : Block -> Bool
        isPaired other =
            Block.isMain other && Block.arePaired block other
    in
    if block.kind /= SkillBlock then
        List.numberOfFirst (\other -> place other > place block) blocks

    else if List.any isPaired blocks then
        List.numberOfFirst isPaired blocks

    else
        List.numberOfFirst (\other -> Block.isMain other || other.kind == CoolDown) blocks


totalSeconds : List Block -> Int
totalSeconds =
    List.map (.prescription >> .format >> Format.totalSeconds) >> List.sum


exercises : Workout -> List Exercise
exercises =
    prescriptions >> List.concatMap Prescription.exercises


prescriptions : Workout -> List Prescription
prescriptions =
    blocksToDo >> NonEmpty.toList >> List.map .prescription


blocksToDo : Workout -> NonEmpty Block
blocksToDo workout =
    let
        toDo : Int -> Block -> Block
        toDo number block =
            case changesIn number workout of
                [] ->
                    block

                some ->
                    Attempt.start (always Nothing) some block |> Attempt.blockToDo
    in
    if workout.remix == Nothing then
        workout.blocks

    else
        NonEmpty.indexedMap toDo workout.blocks


changesIn : Int -> Workout -> List ( Exercise, Change )
changesIn number =
    changes >> List.filter (Tuple.first >> (==) number) >> List.map Tuple.second


uses : Exercise -> Workout -> Bool
uses { id } workout =
    exercises workout |> List.any (\used -> used.id == id)


mainBlocks : Workout -> List Block
mainBlocks =
    blocksToDo >> NonEmpty.toList >> List.filter Block.isMain


{-| Of every option, though you need only one of them.
-}
equipment : Workout -> List Equipment
equipment workout =
    List.concatMap (.format >> Format.equipment) (prescriptions workout)
        ++ List.concatMap .equipment (exercises workout)
        |> Distinct.byId


allSources : Workout -> List Source
allSources { blocks, sources } =
    sources ++ List.concatMap .sources (NonEmpty.toList blocks) |> Distinct.by (.address >> Source.href)


{-| That of its main blocks. When those differ, it is as varied as CrossFit.
-}
style : List Block -> Style
style blocks =
    case blocks |> List.filter Block.isMain |> List.map .style |> Distinct.by identity of
        [ only ] ->
            only

        _ ->
            Style.CrossFit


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
    .blocks >> NonEmpty.toList >> totalSeconds >> Format.timeNeeded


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
        :: Block.needs { prescriptions = prescriptions workout, company = company workout }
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
