port module Library.Check exposing (main)

{-| Runs on the server, where nothing gets published that this app could not read.
`server/library/logic.ts` is the other side of its ports.
-}

import Json.Decode as Decode
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection
import Library.Download as Download exposing (Problem)
import NonEmpty
import Timer.Format as Format
import Workouts.Block exposing (Block)
import Workouts.Prescription exposing (Prescription)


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
    case Download.read { knownBefore = [] } library of
        Ok found ->
            let
                blocks : List Block
                blocks =
                    (Collection.known found.collection).blocks
            in
            found.problems ++ List.concatMap (checkBlock blocks) blocks

        Err error ->
            [ { collection = "", id = "", detail = Decode.errorToString error } ]


checkBlock : List Block -> Block -> List Problem
checkBlock blocks { id, prescription, pairings } =
    List.concat
        [ if hasRoundsBeyondFormat prescription then
            [ "It has more different rounds than its format has rounds." ]

          else
            []
        , pairings
            |> List.filter (\pairing -> not (List.any (\block -> block.id == pairing) blocks))
            |> List.map (\missing -> "There is no block “" ++ missing ++ "” to go well with.")
        ]
        |> List.map (Problem "blocks" id)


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
