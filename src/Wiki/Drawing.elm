module Wiki.Drawing exposing (view, viewBlocks, viewPace, viewPaceLegend, viewResult, viewRounds, viewWaysToFit, viewZoom)

import Exercises.Exercise as Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Timer.Format as Format exposing (Format(..))
import Wiki.Picture exposing (Picture(..))
import Workouts.Attempt as Attempt
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription)
import Workouts.Score as Score
import Workouts.Set as Set exposing (Load, Set, Target(..))
import Workouts.Workout as Workout exposing (Workout)


view : Picture -> Html msg
view picture =
    case picture of
        Zoom workout ->
            onField (viewZoom workout)

        Blocks workout ->
            viewBlocks workout

        Rounds prescription ->
            viewRounds prescription

        PartsOfSet set ->
            onField (viewSet set)

        Pace format ->
            onField
                (Html.div [ Attr.class "flex flex-col gap-2" ]
                    [ Html.p [ Attr.class "text-lg font-bold" ] [ Html.text (Format.describe format) ]
                    , viewPace format
                    , viewPaceLegend
                    ]
                )

        Result result ->
            viewResult result

        WaysToFit exercise ->
            viewWaysToFit exercise


onField : Html msg -> Html msg
onField drawing =
    Html.div [ Attr.class "rounded-xl bg-field p-4 text-on-field" ] [ drawing ]


type Fill
    = Bright
    | Faint
    | WarmUpFill
    | SetFill
    | RestFill
    | NotNeeded


fillClass : Fill -> String
fillClass fill =
    case fill of
        Bright ->
            "bg-on-field text-field"

        Faint ->
            "bg-on-field/15"

        WarmUpFill ->
            "bg-warm-up text-on-warm-up"

        SetFill ->
            "bg-set text-on-set"

        RestFill ->
            "bg-rest-soft text-on-rest-soft"

        NotNeeded ->
            "border-2 border-dashed"


type alias Piece =
    { fill : Fill
    , size : Float
    , title : String
    , detail : String
    }


viewBar : List Piece -> Html msg
viewBar pieces =
    Html.div [ Attr.class "flex gap-0.5" ]
        (List.map
            (\{ fill, size, title, detail } ->
                Html.div
                    [ Attr.class "flex min-h-16 min-w-0 basis-0 flex-col items-center justify-center rounded p-0.5 text-center text-xs leading-tight font-semibold"
                    , Attr.class (fillClass fill)
                    , Attr.style "flex-grow" (String.fromFloat size)
                    ]
                    [ Html.span [] [ Html.text title ]
                    , Html.span [] [ Html.text detail ]
                    ]
            )
            pieces
        )


viewZoom : Workout -> Html msg
viewZoom workout =
    let
        ( { kind, prescription }, _ ) =
            workout.mainBlocks

        ( ( firstSet, otherSets ), _ ) =
            prescription.rounds

        blocks : List Block
        blocks =
            Workout.blocks workout |> NonEmpty.toList

        blockSeconds : Int
        blockSeconds =
            Format.totalSeconds prescription.format

        rounds : Int
        rounds =
            Format.fixedRoundCount prescription.format |> Maybe.withDefault 1

        setCount : Int
        setCount =
            1 + List.length otherSets

        shareAfterMainBlock : Float
        shareAfterMainBlock =
            100 * (1 - toFloat blockSeconds / toFloat (Workout.totalSeconds workout))
    in
    Html.div []
        [ viewLevel "Workout" (minutes (Workout.totalSeconds workout) ++ ", " ++ String.fromInt (List.length blocks) ++ " blocks")
        , blocks |> List.map viewBlockPiece |> viewBar
        , viewBeam { from = shareAfterMainBlock, to = 100 }
        , viewLevel "Block" (Block.kindName (Main kind) ++ ", " ++ String.fromInt rounds ++ " rounds")
        , List.range 1 rounds
            |> List.map
                (\number ->
                    { fill =
                        if number == 1 then
                            Bright

                        else
                            Faint
                    , size = 1
                    , title = "Round " ++ String.fromInt number
                    , detail = minutes (blockSeconds // rounds)
                    }
                )
            |> viewBar
        , viewBeam { from = 0, to = 100 / toFloat rounds }
        , viewLevel "Round" "one pass through the sets, then rest"
        , List.map (\set -> { fill = SetFill, size = 1, title = "Set", detail = Set.targetName set.target ++ " " ++ set.exercise.name }) (firstSet :: otherSets)
            ++ [ { fill = RestFill, size = toFloat setCount, title = "Rest", detail = "until " ++ Format.clockTime (blockSeconds // rounds) } ]
            |> viewBar
        , viewBeam { from = 0, to = 50 / toFloat setCount }
        , viewSet firstSet
        ]


viewBlockPiece : Block -> Piece
viewBlockPiece { kind, prescription } =
    let
        seconds : Int
        seconds =
            Format.totalSeconds prescription.format
    in
    { fill =
        if kind == WarmUp then
            WarmUpFill

        else
            Bright
    , size = toFloat seconds
    , title = Block.kindName kind
    , detail = minutes seconds
    }


viewSet : Set -> Html msg
viewSet { target, load, exercise } =
    Html.div []
        [ viewLevel "Set" "one go at one exercise"
        , viewBar
            (List.concat
                [ [ { fill = Faint, size = 1, title = "Target", detail = targetName target } ]
                , load |> Maybe.map (\given -> [ { fill = Faint, size = 1, title = "Load", detail = loadName given } ]) |> Maybe.withDefault []
                , [ { fill = SetFill, size = 2, title = "Exercise", detail = exercise.name } ]
                ]
            )
        ]


targetName : Target -> String
targetName target =
    case target of
        Reps count ->
            String.fromInt count ++ " reps"

        _ ->
            Set.targetName target


loadName : Load -> String
loadName load =
    Set.weight load |> Maybe.map (\weight -> weight ++ " kg") |> Maybe.withDefault "Heavy"


viewLevel : String -> String -> Html msg
viewLevel title detail =
    Html.p [ Attr.class "mb-1.5 flex flex-wrap items-baseline gap-x-2" ]
        [ Html.strong [ Attr.class "text-lg font-bold" ] [ Html.text title ]
        , Html.span [ Attr.class "text-sm" ] [ Html.text detail ]
        ]


viewBeam : { from : Float, to : Float } -> Html msg
viewBeam { from, to } =
    Html.div
        [ Attr.class "h-7 bg-on-field/20"
        , Attr.style "clip-path" ("polygon(" ++ String.fromFloat from ++ "% 0, " ++ String.fromFloat to ++ "% 0, 100% 100%, 0 100%)")
        ]
        []


viewBlocks : Workout -> Html msg
viewBlocks workout =
    Html.div [ Attr.class "flex flex-col gap-2 rounded-xl border-2 border-line p-3" ]
        (Html.p [ Attr.class "flex flex-wrap items-baseline justify-between gap-x-2" ]
            [ Html.strong [ Attr.class "text-lg font-bold" ] [ Html.text workout.name ]
            , Html.span [ Attr.class "text-sm" ] [ Html.text (minutes (Workout.totalSeconds workout)) ]
            ]
            :: (Workout.blocks workout |> NonEmpty.toList |> List.map viewBlock)
        )


viewBlock : Block -> Html msg
viewBlock { kind, prescription } =
    Html.div
        [ Attr.class "flex flex-col gap-1.5 rounded-lg p-3"
        , Attr.class
            (if kind == WarmUp then
                "bg-warm-up text-on-warm-up"

             else
                "bg-card"
            )
        ]
        [ Html.p [ Attr.class "flex flex-wrap items-baseline justify-between gap-x-2" ]
            [ Html.strong [ Attr.class "font-bold" ] [ Html.text (Block.kindName kind) ]
            , Html.span [ Attr.class "text-sm" ] [ Html.text (Format.describe prescription.format) ]
            ]
        , Format.fixedRoundCount prescription.format |> Maybe.map viewTicks |> Maybe.withDefault (Html.text "")
        , Html.p [ Attr.class "text-sm" ]
            [ Html.text (Prescription.roundRows 1 prescription |> List.map (\{ amount, name } -> amount ++ " " ++ name) |> String.join ", ") ]
        ]


viewTicks : Int -> Html msg
viewTicks count =
    Html.div [ Attr.class "flex gap-0.5", Attr.attribute "aria-hidden" "true" ]
        (List.repeat count (Html.div [ Attr.class "h-3 flex-1 rounded-sm bg-accent" ] []))


viewRounds : Prescription -> Html msg
viewRounds prescription =
    let
        count : Int
        count =
            Format.fixedRoundCount prescription.format |> Maybe.withDefault 1
    in
    Html.ol [ Attr.class "flex flex-col gap-1.5 rounded-xl border-2 border-line p-3" ]
        (List.range 1 count |> List.map (\number -> viewRound (hasRestAfter number prescription.format) number prescription))


viewRound : Bool -> Int -> Prescription -> Html msg
viewRound restFollows number prescription =
    let
        ( first, others ) =
            NonEmpty.getCycling (number - 1) prescription.rounds
    in
    Html.li [ Attr.class "flex items-center gap-1 text-sm" ]
        [ Html.span [ Attr.class "w-16 shrink-0" ] [ Html.text ("Round " ++ String.fromInt number) ]
        , Html.div [ Attr.class "flex min-w-0 flex-1 flex-wrap gap-0.5 text-center text-xs leading-tight font-semibold" ]
            (List.map (\{ target, exercise } -> viewStretch SetFill (Set.targetName target ++ " " ++ exercise.name)) (first :: others)
                ++ (if restFollows then
                        [ viewStretch RestFill "Rest" ]

                    else
                        []
                   )
            )
        ]


viewStretch : Fill -> String -> Html msg
viewStretch fill label =
    Html.span
        [ Attr.class "flex min-h-9 min-w-14 flex-1 items-center justify-center rounded p-0.5"
        , Attr.class (fillClass fill)
        ]
        [ Html.text label ]


hasRestAfter : Int -> Format -> Bool
hasRestAfter round format =
    case format of
        ForTime _ ->
            False

        Amrap _ ->
            False

        RoundsWithRest { rounds } ->
            round < rounds

        Emom _ ->
            True

        Intervals { rounds } ->
            round < rounds


{-| How long the athlete takes is made up. What the clock decides is to scale.
-}
viewPace : Format -> Html msg
viewPace format =
    Html.div [ Attr.class "flex h-10 gap-0.5", Attr.attribute "aria-hidden" "true" ]
        (paceOf format
            |> List.map
                (\( fill, size ) ->
                    Html.div
                        [ Attr.class "basis-0 rounded"
                        , Attr.class (fillClass fill)
                        , Attr.style "flex-grow" (String.fromFloat size)
                        ]
                        []
                )
        )


viewPaceLegend : Html msg
viewPaceLegend =
    Html.ul [ Attr.class "flex flex-wrap gap-x-4 gap-y-1 text-sm" ]
        ([ ( Bright, "Work" ), ( RestFill, "Rest" ), ( Faint, "Unfinished round" ), ( NotNeeded, "Time left" ) ]
            |> List.map
                (\( fill, label ) ->
                    Html.li [ Attr.class "flex items-center gap-1.5" ]
                        [ Html.span [ Attr.class "size-4 rounded-sm", Attr.class (fillClass fill) ] []
                        , Html.text label
                        ]
                )
        )


paceOf : Format -> List ( Fill, Float )
paceOf format =
    case format of
        ForTime { rounds } ->
            (List.range 1 rounds |> List.map (\round -> ( Bright, 5 / toFloat round + 2 )))
                ++ [ ( NotNeeded, 3 ) ]

        Amrap _ ->
            [ ( Bright, 4 ), ( Bright, 4.5 ), ( Bright, 5 ), ( Faint, 1.5 ) ]

        RoundsWithRest { rounds } ->
            List.range 1 rounds
                |> List.concatMap (\round -> [ ( RestFill, 2 ), ( Bright, 3 + 0.5 * toFloat round ) ])
                |> List.drop 1

        Emom { rounds } ->
            List.range 1 rounds
                |> List.concatMap
                    (\round ->
                        let
                            work : Float
                            work =
                                2.5 + 0.3 * toFloat round
                        in
                        [ ( Bright, work ), ( RestFill, 5 - work ) ]
                    )

        Intervals { rounds, workSeconds, restSeconds } ->
            List.repeat rounds [ ( RestFill, toFloat restSeconds ), ( Bright, toFloat workSeconds ) ]
                |> List.concat
                |> List.drop 1


viewResult : BlockResult -> Html msg
viewResult { attempt, score } =
    Html.div [ Attr.class "flex flex-col gap-3 rounded-xl border-2 border-line p-4" ]
        [ Html.p [ Attr.class "flex items-center justify-between gap-2" ]
            [ Html.strong [ Attr.class "text-2xl font-bold tabular-nums" ] [ Html.text (Score.describe score) ]
            , Html.span [ Attr.class "rounded bg-warm-up px-2 py-1 font-bold text-on-warm-up" ]
                [ Html.text (Attempt.ratingName (Attempt.rating attempt)) ]
            ]
        , viewLines
            (Format.describe attempt.block.prescription.format
                :: (case Prescription.overview (Attempt.prescriptionWithChanges attempt) of
                        EveryRound rows ->
                            List.map (\{ amount, name } -> amount ++ " " ++ name) rows

                        RoundByRound rounds ->
                            NonEmpty.toList rounds |> List.concat |> List.map (\{ amount, name } -> amount ++ " " ++ name)
                   )
            )
        , if List.isEmpty attempt.changes then
            Html.text ""

          else
            Html.p [ Attr.class "text-sm font-semibold" ]
                [ Html.text
                    ("Changed: "
                        ++ (attempt.changes
                                |> List.map (\( exercise, change ) -> exercise.name ++ " → " ++ String.toLower (Attempt.changeName change))
                                |> String.join ", "
                           )
                    )
                ]
        ]


viewLines : List String -> Html msg
viewLines lines =
    Html.ul [ Attr.class "flex flex-col divide-y divide-line/40" ]
        (List.map (\line -> Html.li [ Attr.class "py-1.5" ] [ Html.text line ]) lines)


viewWaysToFit : Exercise -> Html msg
viewWaysToFit exercise =
    Html.dl [ Attr.class "flex flex-col gap-2" ]
        [ viewWay "To prepare: a skill" (Exercise.skills exercise |> List.map .name) "A small exercise you practise before the bigger one."
        , viewWay "For your level: a scaling" (List.map Exercise.scalingTitle exercise.scalings) "The same exercise made easier. A lighter load is a scaling too."
        , viewWay "For your equipment: a substitute" (Exercise.substitutes exercise |> List.map .name) "Another exercise that does a similar job."
        ]


viewWay : String -> List String -> String -> Html msg
viewWay title examples explanation =
    Html.div [ Attr.class "rounded-lg bg-pale p-4" ]
        [ Html.dt [ Attr.class "text-sm font-semibold" ] [ Html.text title ]
        , Html.dd [ Attr.class "text-xl font-bold" ] [ Html.text (String.join ", " examples) ]
        , Html.dd [ Attr.class "text-sm" ] [ Html.text explanation ]
        ]


minutes : Int -> String
minutes seconds =
    if modBy 60 seconds == 0 then
        String.fromInt (seconds // 60) ++ " min"

    else
        Format.clockTime seconds
