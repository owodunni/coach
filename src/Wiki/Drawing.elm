module Wiki.Drawing exposing (scoredBy, view, viewBlocks, viewPace, viewPaceLegend, viewResult, viewRounds, viewWaysToFit, viewZoom)

import Exercises.Exercise as Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Timer.Format as Format exposing (Format(..))
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links as Links exposing (Links)
import Wiki.Picture exposing (Picture(..))
import Wiki.Word as Word exposing (Definition)
import Workouts.Attempt as Attempt
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription)
import Workouts.Score as Score exposing (Measure(..))
import Workouts.Set as Set exposing (Load, Set, Target(..))
import Workouts.Workout as Workout exposing (Workout)


view : Links Route -> Picture -> Html msg
view links picture =
    case picture of
        Zoom workout ->
            onField (viewZoom links workout)

        Blocks workout ->
            viewBlocks links workout

        Rounds prescription ->
            viewRounds links prescription

        PartsOfSet set ->
            onField (viewSet links set)

        Pace format ->
            onField
                (Html.div [ Attr.class "flex flex-col gap-2" ]
                    [ Html.p [ Attr.class "text-lg font-bold" ] (LinkedText.view links (Format.describe format))
                    , viewPace format
                    , viewPaceLegend links
                    ]
                )

        Result result ->
            viewResult links result

        WaysToFit exercise ->
            viewWaysToFit links exercise

        Scores blocks ->
            viewScores links blocks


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
    , word : Definition
    , title : String
    , detail : String
    }


viewBar : Links Route -> List Piece -> Html msg
viewBar links pieces =
    Html.div [ Attr.class "flex gap-0.5" ]
        (List.map
            (\{ fill, size, word, title, detail } ->
                viewLinkedBox (Links.find word.title links)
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


viewLinkedBox : Maybe Route -> List (Html.Attribute msg) -> List (Html msg) -> Html msg
viewLinkedBox page attributes =
    case page of
        Just route ->
            Html.a (Attr.href (Route.toHref route) :: attributes)

        Nothing ->
            Html.div attributes


viewZoom : Links Route -> Workout -> Html msg
viewZoom links workout =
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
        [ viewLevel links "Workout" (minutes (Workout.totalSeconds workout) ++ ", " ++ String.fromInt (List.length blocks) ++ " blocks")
        , blocks |> List.map viewBlockPiece |> viewBar links
        , viewBeam { from = shareAfterMainBlock, to = 100 }
        , viewLevel links "Block" (Block.kindName (Main kind) ++ ", " ++ String.fromInt rounds ++ " rounds")
        , List.range 1 rounds
            |> List.map
                (\number ->
                    { fill =
                        if number == 1 then
                            Bright

                        else
                            Faint
                    , size = 1
                    , word = Word.definition Glossary.round
                    , title = "Round " ++ String.fromInt number
                    , detail = minutes (blockSeconds // rounds)
                    }
                )
            |> viewBar links
        , viewBeam { from = 0, to = 100 / toFloat rounds }
        , viewLevel links "Round" "one pass through the sets, then rest"
        , List.map (\set -> { fill = SetFill, size = 1, word = Word.definition Glossary.set, title = "Set", detail = Set.targetName set.target ++ " " ++ set.exercise.name }) (firstSet :: otherSets)
            ++ [ { fill = RestFill, size = toFloat setCount, word = Word.definition Glossary.rest, title = "Rest", detail = "until " ++ Format.clockTime (blockSeconds // rounds) } ]
            |> viewBar links
        , viewBeam { from = 0, to = 50 / toFloat setCount }
        , viewSet links firstSet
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
    , word = kindWord kind
    , title = Block.kindName kind
    , detail = minutes seconds
    }


kindWord : Kind -> Definition
kindWord kind =
    case kind of
        WarmUp ->
            Word.definition Glossary.warmUp

        SkillBlock ->
            Word.definition Glossary.skillBlock

        Main Strength ->
            Word.definition Glossary.strength

        Main Metcon ->
            Word.definition Glossary.metcon


viewSet : Links Route -> Set -> Html msg
viewSet links { target, load, exercise } =
    Html.div []
        [ viewLevel links "Set" "one go at one exercise"
        , viewBar links
            (List.concat
                [ [ { fill = Faint, size = 1, word = Word.definition Glossary.target, title = "Target", detail = targetName target } ]
                , load |> Maybe.map (\given -> [ { fill = Faint, size = 1, word = Word.definition Glossary.load, title = "Load", detail = loadName given } ]) |> Maybe.withDefault []
                , [ { fill = SetFill, size = 2, word = Word.definition Glossary.exercise, title = "Exercise", detail = exercise.name } ]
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


viewLevel : Links Route -> String -> String -> Html msg
viewLevel links title detail =
    Html.p [ Attr.class "mb-1.5 flex flex-wrap items-baseline gap-x-2" ]
        [ Html.strong [ Attr.class "text-lg font-bold" ] (LinkedText.view links title)
        , Html.span [ Attr.class "text-sm" ] (LinkedText.view links detail)
        ]


viewBeam : { from : Float, to : Float } -> Html msg
viewBeam { from, to } =
    Html.div
        [ Attr.class "h-7 bg-on-field/20"
        , Attr.style "clip-path" ("polygon(" ++ String.fromFloat from ++ "% 0, " ++ String.fromFloat to ++ "% 0, 100% 100%, 0 100%)")
        ]
        []


viewBlocks : Links Route -> Workout -> Html msg
viewBlocks links workout =
    Html.div [ Attr.class "flex flex-col gap-2 rounded-xl border-2 border-line p-3" ]
        (Html.p [ Attr.class "flex flex-wrap items-baseline justify-between gap-x-2" ]
            [ Html.strong [ Attr.class "text-lg font-bold" ] (LinkedText.view links workout.name)
            , Html.span [ Attr.class "text-sm" ] [ Html.text (minutes (Workout.totalSeconds workout)) ]
            ]
            :: (Workout.blocks workout |> NonEmpty.toList |> List.map (viewBlock links))
        )


viewBlock : Links Route -> Block -> Html msg
viewBlock links { kind, prescription } =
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
            [ Html.strong [ Attr.class "font-bold" ] [ LinkedText.viewName links { name = (kindWord kind).title, shownAs = Block.kindName kind } ]
            , Html.span [ Attr.class "text-sm" ] (LinkedText.view links (Format.describe prescription.format))
            ]
        , Format.fixedRoundCount prescription.format |> Maybe.map viewTicks |> Maybe.withDefault (Html.text "")
        , Html.p [ Attr.class "text-sm" ]
            (LinkedText.view links (Prescription.roundRows 1 prescription |> List.map (\{ amount, name } -> amount ++ " " ++ name) |> String.join ", "))
        ]


viewTicks : Int -> Html msg
viewTicks count =
    Html.div [ Attr.class "flex gap-0.5", Attr.attribute "aria-hidden" "true" ]
        (List.repeat count (Html.div [ Attr.class "h-3 flex-1 rounded-sm bg-accent" ] []))


viewRounds : Links Route -> Prescription -> Html msg
viewRounds links prescription =
    let
        count : Int
        count =
            Format.fixedRoundCount prescription.format |> Maybe.withDefault 1
    in
    Html.ol [ Attr.class "flex flex-col gap-1.5 rounded-xl border-2 border-line p-3" ]
        (List.range 1 count |> List.map (\number -> viewRound links (hasRestAfter number prescription.format) number prescription))


viewRound : Links Route -> Bool -> Int -> Prescription -> Html msg
viewRound links restFollows number prescription =
    let
        ( first, others ) =
            NonEmpty.getCycling (number - 1) prescription.rounds
    in
    Html.li [ Attr.class "flex items-center gap-1 text-sm" ]
        [ Html.span [ Attr.class "w-16 shrink-0" ] [ Html.text ("Round " ++ String.fromInt number) ]
        , Html.div [ Attr.class "flex min-w-0 flex-1 flex-wrap gap-0.5 text-center text-xs leading-tight font-semibold" ]
            (List.map (\{ target, exercise } -> viewStretch links SetFill { name = exercise.name, shownAs = Set.targetName target ++ " " ++ exercise.name }) (first :: others)
                ++ (if restFollows then
                        [ viewStretch links RestFill { name = (Word.definition Glossary.rest).title, shownAs = "Rest" } ]

                    else
                        []
                   )
            )
        ]


viewStretch : Links Route -> Fill -> { name : String, shownAs : String } -> Html msg
viewStretch links fill { name, shownAs } =
    viewLinkedBox (Links.find name links)
        [ Attr.class "flex min-h-11 min-w-14 flex-1 items-center justify-center rounded p-0.5"
        , Attr.class (fillClass fill)
        ]
        [ Html.text shownAs ]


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


viewPaceLegend : Links Route -> Html msg
viewPaceLegend links =
    Html.ul [ Attr.class "flex flex-wrap gap-x-4 gap-y-1 text-sm" ]
        ([ ( Bright, "Work" ), ( RestFill, "Rest" ), ( Faint, "Unfinished round" ), ( NotNeeded, "Time left" ) ]
            |> List.map
                (\( fill, label ) ->
                    Html.li [ Attr.class "flex items-center gap-1.5" ]
                        [ Html.span [ Attr.class "size-4 rounded-sm", Attr.class (fillClass fill) ] []
                        , Html.span [] (LinkedText.view links label)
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


viewResult : Links Route -> BlockResult -> Html msg
viewResult links { attempt, score } =
    Html.div [ Attr.class "flex flex-col gap-3 rounded-xl border-2 border-line p-4" ]
        [ Html.p [ Attr.class "flex items-center justify-between gap-2" ]
            [ Html.strong [ Attr.class "text-2xl font-bold tabular-nums" ] [ Html.text (Score.describe score) ]
            , Html.span [ Attr.class "rounded bg-warm-up px-2 py-1 font-bold text-on-warm-up" ]
                (LinkedText.view links (Attempt.ratingName (Attempt.rating attempt)))
            ]
        , viewLines links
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
                (LinkedText.view links
                    ("Changed: "
                        ++ (attempt.changes
                                |> List.map (\( exercise, change ) -> exercise.name ++ " → " ++ String.toLower (Attempt.changeName change))
                                |> String.join ", "
                           )
                    )
                )
        ]


viewLines : Links Route -> List String -> Html msg
viewLines links lines =
    Html.ul [ Attr.class "flex flex-col divide-y divide-line/40" ]
        (List.map (\line -> Html.li [ Attr.class "py-1.5" ] (LinkedText.view links line)) lines)


viewScores : Links Route -> List ( String, Block ) -> Html msg
viewScores links blocks =
    Html.dl [ Attr.class "flex flex-col divide-y divide-line/40 rounded-xl border-2 border-line px-4 py-2" ]
        (List.map
            (\( title, block ) ->
                Html.div [ Attr.class "py-2" ]
                    [ Html.dt [ Attr.class "font-semibold" ] (LinkedText.view links title)
                    , Html.dd [ Attr.class "text-sm" ] (LinkedText.view links (Exercise.scalingTitle (scoredBy (Score.measure block))))
                    ]
            )
            blocks
        )


scoredBy : Measure -> String
scoredBy measure =
    case measure of
        ByTime ->
            "your time, or how far you were at the cap"

        ByRounds ->
            "rounds plus extra repetitions, such as 7 + 14"

        ByFinishing ->
            "completed, or how far you were at the cap"

        ByLoad _ ->
            "the heaviest load"

        ByCompletion ->
            "completed"


viewWaysToFit : Links Route -> Exercise -> Html msg
viewWaysToFit links exercise =
    Html.dl [ Attr.class "flex flex-col gap-2" ]
        [ viewWay links "To prepare: a skill" (Exercise.skills exercise |> List.map .name) "A small exercise you practise before the bigger one."
        , viewWay links "For your level: a scaling" (List.map Exercise.scalingTitle exercise.scalings) "An easier way to do it. A lighter load is a scaling too."
        , viewWay links "For your equipment: a substitute" (Exercise.substitutes exercise |> List.map .name) "Another exercise that does a similar job, with other equipment or none."
        ]


viewWay : Links Route -> String -> List String -> String -> Html msg
viewWay links title examples explanation =
    Html.div [ Attr.class "rounded-lg bg-pale p-4" ]
        [ Html.dt [ Attr.class "text-sm font-semibold" ] (LinkedText.view links title)
        , Html.dd [ Attr.class "text-xl font-bold" ] (LinkedText.view links (String.join ", " examples))
        , Html.dd [ Attr.class "text-sm" ] (LinkedText.view links explanation)
        ]


minutes : Int -> String
minutes seconds =
    if modBy 60 seconds == 0 then
        String.fromInt (seconds // 60) ++ " min"

    else
        Format.clockTime seconds
