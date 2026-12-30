module Wiki.WheelDrawing exposing (Handlers, view)

import Exercises.EquipmentLibrary as Equipment
import Exercises.Library as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Keyed
import Id exposing (WorkoutId)
import List.Extra as List
import Preferences.Preference as Preference exposing (Choosable, Preference, Subject)
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import Svg exposing (Svg)
import Svg.Attributes
import Svg.Events
import Today.WorkoutOfTheDay exposing (Wait(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.Optional as Optional
import UI.RowList as RowList
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Wheel as Wheel exposing (Changed, Place, Step(..), Wheel)
import Workouts.Library as Library
import Workouts.Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


type alias Handlers msg =
    { onStep : Step -> msg, onStar : msg, onToggle : Choosable -> Preference -> msg, onAnother : msg, onNextDay : msg, onTap : WorkoutId -> msg }


view : Links Route -> Handlers msg -> { tapped : Maybe WorkoutId } -> Wheel -> Html msg
view links handlers { tapped } wheel =
    let
        places : List Place
        places =
            Wheel.places wheel
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        [ Html.p [] (LinkedText.view links "An example with the workouts that come with the app, for 30 minutes and the equipment of a small gym. You did the workout of the day every day of the week before.")
        , Choice.viewChips
            { label = "Steps"
            , chips =
                Wheel.steps
                    |> List.map (\step -> { label = stepName step, icon = Nothing, chosen = Wheel.step wheel == step, onPress = handlers.onStep step })
            }
        , viewWheel handlers.onTap tapped places wheel
        , viewLegend links
        , viewNext handlers wheel
        , viewChoices links handlers wheel
        , Html.p [ Attr.attribute "aria-live" "polite" ] (LinkedText.view links (explain places wheel))
        , viewNames places wheel
        ]


stepName : Step -> String
stepName step =
    case step of
        WhatFits ->
            "What fits"

        NotLikeYesterday ->
            "Not like yesterday"

        NotInSevenDays ->
            "Not in seven days"

        SomethingElse ->
            "Something else"

        ByChance ->
            "By chance"


viewNext : Handlers msg -> Wheel -> Html msg
viewNext { onStep, onAnother, onNextDay } wheel =
    Html.div [ Attr.class "flex flex-col gap-3" ]
        (case Wheel.afterThis wheel of
            Just ByChance ->
                [ Button.primary { label = "Spin the wheel", onPress = onStep ByChance } ]

            Just next ->
                [ Button.primary { label = "Next step", onPress = onStep next } ]

            Nothing ->
                [ Button.primary { label = "Do it, and go to the next day", onPress = onNextDay }
                , Button.quiet { label = "Another workout", onPress = onAnother }
                ]
        )


{-| One name for a block and a workout, so that you see what the difference is.
-}
viewChoices : Links Route -> Handlers msg -> Wheel -> Html msg
viewChoices links { onStar, onToggle } wheel =
    let
        choosing : PreferenceView.Choosing msg
        choosing =
            { preferences = Wheel.preferences wheel, onToggle = onToggle }

        viewChoice : { kind : String, name : String, subject : Subject } -> Html msg
        viewChoice { kind, name, subject } =
            RowList.plain { title = name, detail = kind }
                |> RowList.withAction (Html.div [ Attr.class "flex text-ink-soft" ] (PreferenceView.viewInCorner choosing subject (name ++ ", " ++ String.toLower kind)))
    in
    Html.section [ Attr.class "flex flex-col gap-2" ]
        [ Html.p [] (LinkedText.view links "Press a star, or the circle with a line through it to avoid something, and see what happens to the wheel. Take one back before you choose the other:")
        , RowList.view
            [ RowList.plain { title = Equipment.dumbbells.name, detail = "Equipment" }
                |> RowList.withAction (Html.div [ Attr.class "text-ink-soft" ] [ Button.star { name = Equipment.dumbbells.name, isStarred = Wheel.hasStar wheel, onStar = onStar } ])
            , viewChoice { kind = "Exercise", name = Exercises.dumbbellSnatch.name, subject = Preference.forExercise Exercises.dumbbellSnatch.id }
            , viewChoice { kind = "Block", name = Library.dumbbellDevil.name, subject = Preference.forBlock Library.dumbbellDevil.id }
            , viewChoice { kind = "Workout", name = Library.dumbbellDevil.name, subject = Preference.forWorkout (Library.alone Library.dumbbellDevil).id }
            ]
        ]


explain : List Place -> Wheel -> String
explain places wheel =
    case Wheel.step wheel of
        WhatFits ->
            "Day "
                ++ String.fromInt (Wheel.day wheel)
                ++ ". Every workout that fits the filter has a place. In some, a substitute takes the place of an exercise. One from the library has twice the width of a composed one, or of one with a substitute that the app put in, and a favourite makes it six times as wide. What you avoid is left out, or something else takes its place."

        NotLikeYesterday ->
            "Yesterday it was " ++ Maybe.withDefault "another workout" (Wheel.yesterdays wheel) ++ ". What has the same main block, or shares at least half of the main zones of the two together, waits."

        NotInSevenDays ->
            "What has a main block of the last seven days waits too."

        SomethingElse ->
            "Of the others, the half that is most like the last three days waits."

        ByChance ->
            (if List.any (\{ waits } -> waits == Nothing) places then
                "The wider the place, the better the chance."

             else
                "Every other workout has had its turn, so one that waits comes back."
            )
                ++ " The date decides where the wheel stops, so on the same day it is always the same."


{-| The names of what you avoid, of what waits from this step on, or the chance of each when the wheel spins. The wheel itself is not for a screen reader.
-}
viewNames : List Place -> Wheel -> Html msg
viewNames places wheel =
    let
        rows : (Place -> Maybe String) -> List (Html msg)
        rows valueOf =
            List.filterMap
                (\place ->
                    valueOf place
                        |> Maybe.map (\value -> viewRow { name = nameAmong places place.workout, value = value })
                )
                places

        waiting : List (Html msg)
        waiting =
            rows
                (\place ->
                    if Wheel.waitsAt (Wheel.step wheel) place && not (isBefore (Wheel.step wheel) place) then
                        reason place

                    else
                        Nothing
                )

        shown : List (Html msg)
        shown =
            case Wheel.step wheel of
                ByChance ->
                    rows (.part >> percent >> Just)

                WhatFits ->
                    Wheel.changedByAvoiding wheel |> List.map (viewChanged places)

                NotLikeYesterday ->
                    waiting

                NotInSevenDays ->
                    waiting

                SomethingElse ->
                    waiting
    in
    Optional.unless (List.isEmpty shown) (RowList.view shown)


viewChanged : List Place -> Changed -> Html msg
viewChanged places { before, after } =
    case after of
        Just workout ->
            viewRow { name = nameAmong places workout, value = "Changed" }

        Nothing ->
            viewRow { name = before.name, value = "Left out" }


viewRow : { name : String, value : String } -> Html msg
viewRow { name, value } =
    Html.div [ Attr.class "flex min-h-12 items-center justify-between gap-4 px-4 py-2" ]
        [ Html.span [] [ Html.text name ]
        , Html.span [ Attr.class "shrink-0 text-detail text-ink-soft tabular-nums" ] [ Html.text value ]
        ]


{-| A composed workout can have the name of the one in the library with the same main block.
-}
nameAmong : List Place -> Workout -> String
nameAmong places workout =
    if WorkoutId.isComposed workout.id && List.any (\other -> other.workout.name == workout.name && not other.isComposed) places then
        workout.name ++ ", composed"

    else
        workout.name


{-| It waited already in the step before.
-}
isBefore : Step -> Place -> Bool
isBefore step place =
    Wheel.steps
        |> List.take (List.numberOfFirst ((==) step) Wheel.steps)
        |> List.any (\before -> Wheel.waitsAt before place)


reason : Place -> Maybe String
reason { waits } =
    Maybe.map
        (\wait ->
            case wait of
                LikeYesterday ->
                    "Like yesterday’s"

                InTheLastDays { daysAgo } ->
                    if daysAgo == 1 then
                        "Yesterday"

                    else
                        String.fromInt daysAgo ++ " days ago"

                LikeTheDaysBefore ->
                    "Too alike"
        )
        waits


percent : Float -> String
percent part =
    String.fromInt (round (100 * part)) ++ "%"


viewLegend : Links Route -> Html msg
viewLegend links =
    Html.ul [ Attr.class "flex flex-wrap gap-x-4 gap-y-1 text-detail" ]
        (List.map
            (\( look, label ) ->
                Html.li [ Attr.class "flex items-center gap-1.5" ]
                    [ look, Html.span [] (LinkedText.view links label) ]
            )
            [ ( Html.span [ Attr.class "size-4 rounded-drawing bg-accent" ] [], "From the library" )
            , ( Html.span [ Attr.class "size-4 rounded-drawing bg-warm-up" ] [], "Composed workout" )
            , ( Html.span [ Attr.class "size-4 rounded-drawing bg-control" ] [], "Waits" )
            , ( Html.span [ Attr.attribute "aria-hidden" "true" ] [ Html.text "★" ], "Has a favourite" )
            ]
        )


viewWheel : (WorkoutId -> msg) -> Maybe WorkoutId -> List Place -> Wheel -> Html msg
viewWheel onTap tapped places wheel =
    let
        landed : Maybe WorkoutId
        landed =
            Wheel.chosen wheel |> Maybe.map .id

        lookedAt : Maybe Place
        lookedAt =
            List.find (\{ workout } -> Just workout.id == tapped) places

        ( spinning, afterSpin ) =
            if landed == Nothing then
                ( Attr.class "", Attr.class "" )

            else if lookedAt == Nothing then
                ( Attr.class "wheel-spins", Attr.class "comes-after-spin" )

            else
                ( Attr.class "wheel-spins", Attr.class "" )

        waits : Place -> Bool
        waits place =
            landed == Nothing && Wheel.waitsAt (Wheel.step wheel) place

        spin : String
        spin =
            String.join " " [ String.fromInt (Wheel.day wheel), Wheel.chosen wheel |> Maybe.map .name |> Maybe.withDefault "" ]
    in
    Html.Keyed.node "div"
        [ Attr.class "relative mx-auto w-full max-w-wheel" ]
        [ ( "wheel " ++ spin
          , Html.div [ spinning, Attr.attribute "aria-hidden" "true" ]
                [ viewCanvas (List.map (viewPlace onTap waits) (positioned landed places)) ]
          )
        , ( "pointer"
          , Html.div [ Attr.class "pointer-events-none absolute inset-0 text-ink", Attr.attribute "aria-hidden" "true" ]
                [ viewCanvas
                    [ Optional.unless (landed == Nothing)
                        (Svg.path [ Svg.Attributes.fill "currentColor", Svg.Attributes.d "M220 84l-12 20h24z" ] [])
                    ]
                ]
          )
        , ( "middle " ++ spin
          , Html.div [ Attr.class "pointer-events-none absolute inset-0 flex flex-col items-center justify-center gap-1 text-center", afterSpin ]
                (viewMiddle waits lookedAt places wheel)
          )
        ]


viewMiddle : (Place -> Bool) -> Maybe Place -> List Place -> Wheel -> List (Html msg)
viewMiddle waits lookedAt places wheel =
    case ( lookedAt, Wheel.chosen wheel ) of
        ( Just place, _ ) ->
            viewName place.workout.name
                (if waits place then
                    Maybe.withDefault "" (reason place)

                 else if Wheel.chosen wheel /= Nothing then
                    percent place.part

                 else if place.isComposed then
                    "Composed"

                 else
                    "From the library"
                )

        ( Nothing, Just workout ) ->
            viewName workout.name "Workout of the day"

        ( Nothing, Nothing ) ->
            [ Html.span [ Attr.class "text-heading tabular-nums" ] [ Html.text (String.fromInt (List.length (List.filter (waits >> not) places))) ]
            , Html.span [ Attr.class "text-detail" ] [ Html.text "workouts" ]
            ]


viewName : String -> String -> List (Html msg)
viewName name detail =
    [ Html.span [ Attr.class "w-1/2 text-subsection" ] [ Html.text name ]
    , Html.span [ Attr.class "w-1/2 text-detail" ] [ Html.text detail ]
    ]


{-| Where each starts, in turns. What the wheel lands on is at the top.
-}
positioned : Maybe WorkoutId -> List Place -> List { start : Float, isLanded : Bool, place : Place }
positioned landed places =
    let
        before : List Place -> Float
        before =
            List.map .part >> List.sum

        offset : Float
        offset =
            places
                |> List.find (\{ workout } -> Just workout.id == landed)
                |> Maybe.map (\place -> before (List.take (List.numberOfFirst ((==) place) places) places) + place.part / 2)
                |> Maybe.withDefault 0
    in
    List.indexedMap
        (\number place -> { start = before (List.take number places) - offset, isLanded = Just place.workout.id == landed, place = place })
        places


viewCanvas : List (Svg msg) -> Html msg
viewCanvas =
    Svg.svg [ Svg.Attributes.viewBox "0 0 440 440", Svg.Attributes.class "block w-full" ]


viewPlace : (WorkoutId -> msg) -> (Place -> Bool) -> { start : Float, isLanded : Bool, place : Place } -> Svg msg
viewPlace onTap waits { start, isLanded, place } =
    let
        ( from, to ) =
            ( turns start + 0.012, turns (start + place.part) - 0.012 )

        outside : Float
        outside =
            if isLanded then
                218

            else
                206

        isLarge : String
        isLarge =
            if to - from > pi then
                "1"

            else
                "0"

        arc : Float -> String -> Float -> String
        arc radius direction end =
            "A" ++ String.join " " [ String.fromFloat radius, String.fromFloat radius, "0", isLarge, direction, point radius end ]

        ( fill, ink ) =
            if waits place then
                ( Svg.Attributes.class "text-control", Svg.Attributes.class "text-ink-soft" )

            else if place.isComposed then
                ( Svg.Attributes.class "text-warm-up", Svg.Attributes.class "text-on-warm-up" )

            else
                ( Svg.Attributes.class "text-accent", Svg.Attributes.class "text-on-accent" )
    in
    Svg.g [ Svg.Events.onClick (onTap place.workout.id) ]
        [ Svg.path
            [ fill
            , Svg.Attributes.fill "currentColor"
            , Svg.Attributes.d (String.concat [ "M", point outside from, arc outside "1" to, "L", point 118 to, arc 118 "0" from, "Z" ])
            ]
            []
        , Optional.when place.hasFavourite
            (Svg.text_
                [ ink
                , Svg.Attributes.fill "currentColor"
                , Svg.Attributes.textAnchor "middle"
                , Svg.Attributes.dominantBaseline "central"
                , Svg.Attributes.fontSize "20"
                , Svg.Attributes.x (String.fromFloat (across 164 ((from + to) / 2)))
                , Svg.Attributes.y (String.fromFloat (down 164 ((from + to) / 2)))
                ]
                [ Svg.text "★" ]
            )
        ]


point : Float -> Float -> String
point radius angle =
    String.fromFloat (across radius angle) ++ " " ++ String.fromFloat (down radius angle)


across : Float -> Float -> Float
across radius angle =
    220 + radius * sin angle


down : Float -> Float -> Float
down radius angle =
    220 - radius * cos angle
