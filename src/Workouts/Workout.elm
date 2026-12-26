module Workouts.Workout exposing (Workout, allSources, arrange, company, countName, describeWithNeeds, equipment, exercises, insert, sets, timeNeeded, totalSeconds, uses)

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Source as Source exposing (Source)
import Exercises.Video exposing (Video)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format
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
    }


{-| Says what is wrong when the blocks cannot be a workout in this order.
-}
arrange : List Block -> Result String (NonEmpty Block)
arrange blocks =
    case NonEmpty.fromList blocks of
        Just (( _, others ) as arranged) ->
            if List.any (.kind >> (==) WarmUp) others then
                Err "A workout has only one warm-up, and it comes first."

            else if Block.isMain (NonEmpty.last arranged) then
                Ok arranged

            else
                Err "A workout ends with a main block: strength or a metcon."

        Nothing ->
            Err "A workout needs a main block: strength or a metcon."


{-| Puts a block where it belongs: a warm-up first, and a skill block before what it goes well with.
-}
insert : Block -> List Block -> List Block
insert block blocks =
    case block.kind of
        WarmUp ->
            block :: List.filter (.kind >> (/=) WarmUp) blocks

        SkillBlock ->
            let
                isPaired : Block -> Bool
                isPaired other =
                    Block.isMain other && Block.arePaired block other
            in
            if List.any isPaired blocks then
                insertBefore isPaired block blocks

            else
                insertBefore Block.isMain block blocks

        Main _ ->
            blocks ++ [ block ]


insertBefore : (Block -> Bool) -> Block -> List Block -> List Block
insertBefore isPlace block blocks =
    let
        place : Int
        place =
            blocks
                |> List.indexedMap Tuple.pair
                |> List.filter (Tuple.second >> isPlace)
                |> List.head
                |> Maybe.map Tuple.first
                |> Maybe.withDefault (List.length blocks)
    in
    List.take place blocks ++ block :: List.drop place blocks


totalSeconds : Workout -> Int
totalSeconds { blocks } =
    NonEmpty.toList blocks |> List.map (.prescription >> .format >> Format.totalSeconds) |> List.sum


exercises : Workout -> List Exercise
exercises =
    sets >> List.concatMap (.options >> NonEmpty.toList)


sets : Workout -> List Set
sets { blocks } =
    NonEmpty.toList blocks |> List.concatMap (.prescription >> Prescription.allSets)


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
