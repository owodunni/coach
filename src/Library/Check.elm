port module Library.Check exposing (main)

{-| Runs on the server, where nothing gets published that this app could not read.
`server/library/logic.ts` is the other side of its ports.
-}

import Exercises.Exercise exposing (Exercise, Substitute(..))
import Json.Decode as Decode
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection
import Library.Download as Download exposing (Problem)
import NonEmpty
import Timer.Format as Format
import Workouts.Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Set)


port libraries : (Value -> msg) -> Sub msg


port problems : Value -> Cmd msg


main : Program () () Value
main =
    Platform.worker
        { init = \() -> ( (), Cmd.none )
        , update = \library () -> ( (), check library |> Encode.list encodeProblem |> problems )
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
            [ { collection = "", id = "", detail = Decode.errorToString error } ]


checkExercise : List Exercise -> Exercise -> List Problem
checkExercise exercises { id, substitutes } =
    substitutes
        |> List.filter (\(Substitute _ substitute) -> substitute == id || not (List.any (\exercise -> exercise.id == substitute) exercises))
        |> List.map (\(Substitute _ substitute) -> Problem "exercises" id ("There is no other exercise “" ++ substitute ++ "” to do instead."))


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
            |> List.map (\missing -> "There is no block “" ++ missing ++ "” to go well with.")
        ]
        |> List.map (Problem "blocks" id)


hasLargerSmallerTarget : Set -> Bool
hasLargerSmallerTarget { target, smallerTarget } =
    smallerTarget |> Maybe.map (Set.isSmallerThan target >> not) |> Maybe.withDefault False


hasRoundsBeyondFormat : Prescription -> Bool
hasRoundsBeyondFormat { format, rounds } =
    Format.fixedRoundCount format
        |> Maybe.map (\count -> NonEmpty.length rounds > count)
        |> Maybe.withDefault False


encodeProblem : Problem -> Value
encodeProblem { collection, id, detail } =
    Encode.object
        [ ( "collection", Encode.string collection )
        , ( "id", Encode.string id )
        , ( "detail", Encode.string detail )
        ]
