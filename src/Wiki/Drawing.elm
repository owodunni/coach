module Wiki.Drawing exposing (scoredBy, view, viewBlocks, viewPace, viewPaceLegend, viewResult, viewRounds, viewWaysToFit, viewZoom)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Sentence
import Timer.Format as Format exposing (CappedRounds, Format(..), TimedRounds(..))
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Optional as Optional
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links as Links exposing (Links)
import Wiki.Picture exposing (Picture(..))
import Wiki.Word as Word exposing (Definition)
import Wiki.WordFor as WordFor
import Workouts.Attempt as Attempt
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.BlockResult exposing (BlockResult)
import Workouts.ChangesView as ChangesView
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription)
import Workouts.Score as Score exposing (Measure(..))
import Workouts.Set as Set exposing (Set)
import Workouts.Workout as Workout exposing (Workout)


view : Links Route -> List Exercise -> Picture -> Html msg
view links exercises picture =
    case picture of
        Zoom workout ->
            onHero (viewZoom links workout)

        Blocks workout ->
            viewBlocks links workout

        Rounds prescription ->
            viewRounds links prescription

        PartsOfSet set ->
            onHero (viewSet links set)

        Pace format ->
            onHero
                (Html.div [ Attr.class "flex flex-col gap-2" ]
                    [ Html.p [ Attr.class "text-subsection" ] (LinkedText.view links (Format.describe format))
                    , viewPace format
                    , viewPaceLegend links
                    ]
                )

        Result result ->
            viewResult links result

        WaysToFit exercise ->
            viewWaysToFit links exercises exercise

        Muscles exercise ->
            ZonesView.view links [ exercise ]

        OneZone zone ->
            ZonesView.viewZone links zone

        OneMuscle muscle ->
            ZonesView.viewMuscle links muscle

        Scores blocks ->
            viewScores links blocks

        Chances candidates ->
            onHero (viewChances links candidates)


onHero : Html msg -> Html msg
onHero drawing =
    Html.div [ Attr.class "rounded-card material-hero p-4" ] [ drawing ]


type Fill
    = Bright
    | Faint
    | EasyFill
    | SetFill
    | RestFill
    | NotNeeded


fillOf : Fill -> Html.Attribute msg
fillOf fill =
    case fill of
        Bright ->
            Attr.class "bg-on-hero text-hero"

        Faint ->
            Attr.class "bg-hero-faint"

        EasyFill ->
            Attr.class "bg-warm-up text-on-warm-up"

        SetFill ->
            Attr.class "bg-set text-on-set"

        RestFill ->
            Attr.class "bg-rest-soft text-on-rest-soft"

        NotNeeded ->
            Attr.class "material-empty"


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
                    [ Attr.class "flex min-h-16 min-w-0 basis-0 flex-col items-center justify-center rounded-drawing p-0.5 text-center text-drawing"
                    , fillOf fill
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
        { kind, prescription } =
            NonEmpty.last workout.blocks

        ( sets, _ ) =
            prescription.rounds

        blocks : List Block
        blocks =
            NonEmpty.toList workout.blocks

        blockSeconds : Int
        blockSeconds =
            Format.totalSeconds prescription.format

        rounds : Int
        rounds =
            Format.fixedRoundCount prescription.format |> Maybe.withDefault 1

        setCount : Int
        setCount =
            List.length sets

        shareBeforeMainBlock : Float
        shareBeforeMainBlock =
            100 * (1 - toFloat blockSeconds / toFloat (Workout.totalSeconds blocks))
    in
    Html.div []
        [ viewLevel links "Workout" (Workout.timeNeeded workout ++ ", " ++ String.fromInt (List.length blocks) ++ " blocks")
        , blocks |> List.map viewBlockPiece |> viewBar links
        , viewBeam { from = shareBeforeMainBlock, to = 100 }
        , viewLevel links "Block" (Block.kindName kind ++ ", " ++ String.fromInt rounds ++ " rounds")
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
        , List.map (\set -> { fill = SetFill, size = 1, word = Word.definition Glossary.set, title = "Set", detail = Set.targetName set.target ++ " " ++ Set.optionsName set.options }) sets
            ++ [ { fill = RestFill, size = toFloat setCount, word = Word.definition Glossary.rest, title = "Rest", detail = "until " ++ Format.clockTime (blockSeconds // rounds) } ]
            |> viewBar links
        , viewBeam { from = 0, to = 50 / toFloat setCount }
        , List.head sets |> Optional.view (viewSet links)
        ]


viewBlockPiece : Block -> Piece
viewBlockPiece { kind, prescription } =
    let
        seconds : Int
        seconds =
            Format.totalSeconds prescription.format
    in
    { fill =
        if isEasy kind then
            EasyFill

        else
            Bright
    , size = toFloat seconds
    , word = WordFor.kind kind
    , title = Block.kindName kind
    , detail = minutes seconds
    }


isEasy : Kind -> Bool
isEasy kind =
    kind == WarmUp || kind == CoolDown


viewSet : Links Route -> Set -> Html msg
viewSet links { target, load, options } =
    Html.div []
        [ viewLevel links "Set" "one go at one exercise"
        , viewBar links
            (List.concat
                [ [ { fill = Faint, size = 1, word = Word.definition Glossary.target, title = "Target", detail = Set.targetInWords target } ]
                , load |> Maybe.map (\given -> [ { fill = Faint, size = 1, word = Word.definition Glossary.load, title = "Load", detail = Sentence.capitalized (Set.loadName given) } ]) |> Maybe.withDefault []
                , [ { fill = SetFill, size = 2, word = Word.definition Glossary.exercise, title = "Exercise", detail = Set.optionsName options } ]
                ]
            )
        ]


viewLevel : Links Route -> String -> String -> Html msg
viewLevel links title detail =
    Html.p [ Attr.class "mb-1.5 flex flex-wrap items-baseline gap-x-2" ]
        [ Html.strong [ Attr.class "text-subsection" ] (LinkedText.view links title)
        , Html.span [ Attr.class "text-detail" ] (LinkedText.view links detail)
        ]


viewBeam : { from : Float, to : Float } -> Html msg
viewBeam { from, to } =
    Html.div
        [ Attr.class "h-7 bg-hero-beam"
        , Attr.style "clip-path" ("polygon(" ++ String.fromFloat from ++ "% 0, " ++ String.fromFloat to ++ "% 0, 100% 100%, 0 100%)")
        ]
        []


viewBlocks : Links Route -> Workout -> Html msg
viewBlocks links workout =
    Html.div [ Attr.class "flex flex-col gap-2 rounded-card material-outline p-3" ]
        (Html.p [ Attr.class "flex flex-wrap items-baseline justify-between gap-x-2" ]
            [ Html.strong [ Attr.class "text-subsection" ] (LinkedText.view links workout.name)
            , Html.span [ Attr.class "text-detail" ] [ Html.text (Workout.timeNeeded workout) ]
            ]
            :: (NonEmpty.toList workout.blocks |> List.map (viewBlock links))
        )


viewBlock : Links Route -> Block -> Html msg
viewBlock links { kind, prescription, goal } =
    Html.div
        [ Attr.class "flex flex-col gap-1.5 rounded-box p-3"
        , Attr.class
            (if isEasy kind then
                "bg-warm-up text-on-warm-up"

             else
                "bg-raised"
            )
        ]
        [ Html.p [ Attr.class "flex flex-wrap items-baseline justify-between gap-x-2" ]
            [ Html.strong [] [ LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind) ]
            , Html.span [ Attr.class "text-detail" ] (LinkedText.view links (Format.describe prescription.format))
            ]
        , Format.fixedRoundCount prescription.format |> Optional.view viewTicks
        , Html.p [ Attr.class "text-detail" ]
            (LinkedText.view links (Prescription.roundRows 1 prescription |> Prescription.describeRound))
        , goal |> Optional.view (\text -> Html.p [ Attr.class "text-detail" ] (LinkedText.view links ("Goal: " ++ text)))
        ]


viewTicks : Int -> Html msg
viewTicks count =
    Html.div [ Attr.class "flex gap-0.5", Attr.attribute "aria-hidden" "true" ]
        (List.repeat count (Html.div [ Attr.class "h-3 flex-1 rounded-drawing bg-accent" ] []))


viewRounds : Links Route -> Prescription -> Html msg
viewRounds links prescription =
    let
        count : Int
        count =
            Format.fixedRoundCount prescription.format |> Maybe.withDefault 1
    in
    Html.ol [ Attr.class "flex flex-col gap-1.5 rounded-card material-outline p-3" ]
        (List.range 1 count |> List.map (\number -> viewRound links (hasRestAfter number prescription.format) number prescription))


viewRound : Links Route -> Bool -> Int -> Prescription -> Html msg
viewRound links restFollows number prescription =
    let
        viewSetInRound : Set -> Html msg
        viewSetInRound { target, options } =
            viewStretch links SetFill { name = Set.optionsName options, shownAs = Set.targetName target ++ " " ++ Set.optionsName options }
    in
    Html.li [ Attr.class "flex items-center gap-1 text-detail" ]
        [ Html.span [ Attr.class "w-16 shrink-0" ] [ Html.text ("Round " ++ String.fromInt number) ]
        , Html.div [ Attr.class "flex min-w-0 flex-1 flex-wrap gap-0.5 text-center text-drawing" ]
            (List.map viewSetInRound (NonEmpty.getCycling (number - 1) prescription.rounds)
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
        [ Attr.class "flex min-h-11 min-w-14 flex-1 items-center justify-center rounded-drawing p-0.5"
        , fillOf fill
        ]
        [ Html.text shownAs ]


hasRestAfter : Int -> Format -> Bool
hasRestAfter round format =
    case format of
        Emom _ ->
            True

        ForTime _ ->
            Format.restAfter round format > 0

        Amrap _ ->
            Format.restAfter round format > 0

        AmrapWithRest _ ->
            Format.restAfter round format > 0

        OwnPace _ _ ->
            Format.restAfter round format > 0

        Intervals _ ->
            Format.restAfter round format > 0

        FollowAlong _ ->
            Format.restAfter round format > 0


{-| How long the athlete takes is made up. What the clock decides is to scale.
-}
viewPace : Format -> Html msg
viewPace format =
    Html.div [ Attr.class "flex h-10 gap-0.5", Attr.attribute "aria-hidden" "true" ]
        (paceOf format
            |> List.map
                (\( fill, size ) ->
                    Html.div
                        [ Attr.class "basis-0 rounded-drawing"
                        , fillOf fill
                        , Attr.style "flex-grow" (String.fromFloat size)
                        ]
                        []
                )
        )


viewPaceLegend : Links Route -> Html msg
viewPaceLegend links =
    Html.ul [ Attr.class "flex flex-wrap gap-x-4 gap-y-1 text-detail" ]
        ([ ( Bright, "Work" ), ( RestFill, "Rest" ), ( Faint, "Unfinished round" ), ( NotNeeded, "Time left" ) ]
            |> List.map
                (\( fill, label ) ->
                    Html.li [ Attr.class "flex items-center gap-1.5" ]
                        [ Html.span [ Attr.class "size-4 rounded-drawing", fillOf fill ] []
                        , Html.span [] (LinkedText.view links label)
                        ]
                )
        )


paceOf : Format -> List ( Fill, Float )
paceOf format =
    case format of
        ForTime settings ->
            roundsAndRests settings (\round -> 5 / toFloat round + 2) ++ [ ( NotNeeded, 3 ) ]

        Amrap _ ->
            [ ( Bright, 4 ), ( Bright, 4.5 ), ( Bright, 5 ), ( Faint, 1.5 ) ]

        AmrapWithRest { times, workSeconds, restSeconds } ->
            List.range 1 times
                |> List.concatMap
                    (\time ->
                        [ ( RestFill, toFloat restSeconds )
                        , ( Bright, 0.7 * toFloat workSeconds )
                        , ( if time == times then
                                Faint

                            else
                                Bright
                          , 0.3 * toFloat workSeconds
                          )
                        ]
                    )
                |> List.drop 1

        OwnPace _ settings ->
            roundsAndRests settings (\round -> 3 + 0.5 * toFloat round)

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

        FollowAlong _ ->
            [ ( Bright, 1 ) ]


roundsAndRests : CappedRounds -> (Int -> Float) -> List ( Fill, Float )
roundsAndRests settings work =
    List.range 1 settings.rounds
        |> List.concatMap (\round -> [ ( Bright, work round ), ( RestFill, toFloat (Format.restAfter round (OwnPace EndedByAthlete settings)) / 45 ) ])
        |> List.filter (\( _, size ) -> size > 0)


viewResult : Links Route -> BlockResult -> Html msg
viewResult links { attempt, score } =
    Html.div [ Attr.class "flex flex-col gap-3 rounded-card material-outline p-4" ]
        [ Html.p [ Attr.class "flex items-center justify-between gap-2" ]
            [ Html.strong [ Attr.class "text-score tabular-nums" ] [ Html.text (Score.describe score) ]
            , Html.strong [ Attr.class "rounded-drawing bg-warm-up px-2 py-1 text-on-warm-up" ]
                (LinkedText.view links (Attempt.ratingName (Attempt.rating attempt)))
            ]
        , viewLines links
            (Format.describe attempt.block.prescription.format
                :: (case Prescription.overview (Attempt.prescriptionToDo attempt) of
                        EveryRound rows ->
                            List.map Prescription.describeRow rows

                        RoundByRound rounds ->
                            List.concatMap .rows rounds |> List.map Prescription.describeRow
                   )
            )
        , Optional.unless (List.isEmpty attempt.changes)
            (Html.div []
                [ Html.p [ Attr.class "text-detail font-strong" ] (LinkedText.view links "Changed:")
                , ChangesView.view links attempt
                ]
            )
        ]


viewLines : Links Route -> List String -> Html msg
viewLines links lines =
    Html.ul [ Attr.class "flex flex-col separated" ]
        (List.map (\line -> Html.li [ Attr.class "py-1.5" ] (LinkedText.view links line)) lines)


viewScores : Links Route -> List ( String, Block ) -> Html msg
viewScores links blocks =
    Html.dl [ Attr.class "flex flex-col separated rounded-card material-outline px-4 py-2" ]
        (List.map
            (\( title, block ) ->
                Html.div [ Attr.class "py-2" ]
                    [ Html.dt [ Attr.class "font-strong" ] (LinkedText.view links title)
                    , Html.dd [ Attr.class "text-detail" ] (LinkedText.view links (Sentence.capitalized (scoredBy (Score.measure block))))
                    ]
            )
            blocks
        )


viewChances : Links Route -> List ( String, WorkoutOfTheDay.Candidate ) -> Html msg
viewChances links candidates =
    let
        weights : List Float
        weights =
            List.map (Tuple.second >> WorkoutOfTheDay.weight) candidates

        highest : Float
        highest =
            List.foldl max 0 weights

        viewPart : List (Html.Attribute msg) -> Float -> Html msg
        viewPart attributes size =
            Html.div (Attr.class "basis-0" :: Attr.style "flex-grow" (String.fromFloat size) :: attributes) []
    in
    Html.dl [ Attr.class "flex flex-col gap-3" ]
        (List.map2
            (\( title, _ ) weight ->
                Html.div [ Attr.class "flex flex-col gap-1" ]
                    [ Html.dt [] (LinkedText.view links title)
                    , Html.dd [ Attr.class "flex items-center gap-2" ]
                        [ Html.div [ Attr.class "flex h-4 flex-1" ]
                            [ viewPart [ Attr.class "rounded-drawing", fillOf Bright ] weight
                            , viewPart [] (highest - weight)
                            ]
                        , Html.strong [ Attr.class "w-10 text-right tabular-nums" ] [ Html.text (String.fromFloat weight ++ "×") ]
                        ]
                    ]
            )
            candidates
            weights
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


viewWaysToFit : Links Route -> List Exercise -> Exercise -> Html msg
viewWaysToFit links exercises exercise =
    Html.dl [ Attr.class "flex flex-col gap-2" ]
        [ viewWay links "To prepare: a skill" (Exercise.skills exercise |> List.map .name) "A small exercise you practise before the bigger one."
        , viewWay links "To make it easier: a scaling" (List.map Sentence.capitalized exercise.scalings) "An easier way to do it. A lighter load or a smaller target is a scaling too."
        , viewWay links "In its place: a substitute" (List.map Exercise.substituteName (Exercise.substitutes exercises exercise)) "Another exercise that does a similar job."
        ]


viewWay : Links Route -> String -> List String -> String -> Html msg
viewWay links title examples explanation =
    Html.div [ Attr.class "rounded-box bg-accent-soft p-4" ]
        [ Html.dt [ Attr.class "text-detail font-strong" ] (LinkedText.view links title)
        , Html.dd [ Attr.class "text-lead font-strong" ] (LinkedText.view links (String.join ", " examples))
        , Html.dd [ Attr.class "text-detail" ] (LinkedText.view links explanation)
        ]


minutes : Int -> String
minutes seconds =
    if modBy 60 seconds == 0 then
        String.fromInt (seconds // 60) ++ " min"

    else
        Format.clockTime seconds
