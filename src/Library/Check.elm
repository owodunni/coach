port module Library.Check exposing (main)

{-| Runs on the server, where nothing gets published that this app could not read.
`server/library/logic.ts` is the other side of its ports.
-}

import Exercises.Exercise exposing (Exercise, Substitute(..))
import Exercises.Json
import Exercises.Muscle as Muscle
import Exercises.Zones as Zones
import Id
import Json.Decode as Decode
import Json.Encode exposing (Value)
import Library.Collection as Collection
import Library.Download as Download exposing (Kind(..), Place(..), Problem)
import NonEmpty
import Timer.Format as Format
import Workouts.Block as Block exposing (Block)
import Workouts.Json
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)
import Workouts.Style as Style


port libraries : (Value -> msg) -> Sub msg


port problems : List ToldProblem -> Cmd msg


{-| The ids that `server/schema.ts` lists too, which a test there compares.
-}
port ids : Ids -> Cmd msg


type alias Ids =
    { kinds : List String, styles : List String, companies : List String, zones : List String, muscles : List String }


main : Program () () Value
main =
    Platform.worker
        { init =
            \() ->
                ( ()
                , ids
                    { kinds = List.map Workouts.Json.kindId Block.allKinds
                    , styles = List.map Workouts.Json.styleId Style.all
                    , companies = List.map Workouts.Json.companyId Block.allCompanies
                    , zones = List.map Exercises.Json.zoneId Zones.all
                    , muscles = List.map Exercises.Json.muscleId Muscle.all
                    }
                )
        , update = \library () -> ( (), check library |> List.map tell |> problems )
        , subscriptions = \() -> libraries identity
        }


check : Value -> List Problem
check library =
    case Download.read [] library of
        Ok found ->
            let
                { exercises, blocks } =
                    Collection.known found.collection
            in
            found.problems ++ List.concatMap (checkExercise exercises) exercises ++ List.concatMap (checkBlock blocks) blocks

        Err error ->
            [ { place = WholeLibrary, detail = Decode.errorToString error } ]


checkExercise : List Exercise -> Exercise -> List Problem
checkExercise exercises { id, substitutes } =
    substitutes
        |> List.filter (\(Substitute _ substitute) -> substitute == id || not (List.any (\exercise -> exercise.id == substitute) exercises))
        |> List.map (\(Substitute _ substitute) -> Problem (Item Exercises (Id.toString id)) ("There is no other exercise “" ++ Id.toString substitute ++ "” to do instead."))


checkBlock : List Block -> Block -> List Problem
checkBlock blocks { id, prescription, pairings } =
    List.concat
        [ if hasRoundsBeyondFormat prescription then
            [ "It has more different rounds than its format has rounds." ]

          else
            []
        , if List.any hasLargerSmallerTarget (Prescription.allSets prescription) then
            [ "A smaller target has to be of the same kind as the target, and smaller." ]

          else
            []
        , pairings
            |> List.filter (\pairing -> not (List.any (\block -> block.id == pairing) blocks))
            |> List.map (\missing -> "There is no block “" ++ Id.toString missing ++ "” to go well with.")
        ]
        |> List.map (Problem (Item Blocks (Id.toString id)))


hasLargerSmallerTarget : Set -> Bool
hasLargerSmallerTarget { target, smallerTarget } =
    smallerTarget |> Maybe.map (Set.isSmallerThan target >> not) |> Maybe.withDefault False


hasRoundsBeyondFormat : Prescription -> Bool
hasRoundsBeyondFormat { format, rounds } =
    Format.fixedRoundCount format
        |> Maybe.map (\count -> NonEmpty.length rounds > count)
        |> Maybe.withDefault False


type alias ToldProblem =
    { collection : String, id : String, detail : String }


tell : Problem -> ToldProblem
tell { place, detail } =
    let
        ( collection, id ) =
            case place of
                WholeLibrary ->
                    ( "", "" )

                Item kind found ->
                    ( collectionName kind, found )
    in
    { collection = collection, id = id, detail = detail }


{-| As `server/schema.ts` calls them.
-}
collectionName : Kind -> String
collectionName kind =
    case kind of
        Groups ->
            "groups"

        Equipment ->
            "equipment"

        Exercises ->
            "exercises"

        Blocks ->
            "blocks"

        Workouts ->
            "workouts"
