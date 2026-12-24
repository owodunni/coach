module Exercises.Page exposing (view)

import Exercises.Equipment as Equipment
import Exercises.Exercise as Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Url.Builder
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Workout as Workout exposing (Workout)


view : Links Route -> List Workout -> Exercise -> Html msg
view links workouts exercise =
    Screen.view (Html.text exercise.name)
        [ Html.p [] [ Html.text exercise.summary ]
        , viewSteps exercise.steps
        , RowList.view [ viewEquipment links exercise, viewVideos exercise ]
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.skill) "Skills to practise first") viewLinks (Exercise.skills exercise)
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.scaling) "Make it easier") viewScalings exercise.scalings
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.substitute) "Without the equipment") viewLinks (Exercise.substitutes exercise)
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.workout) "Workouts with it") viewWorkouts (List.filter (Workout.uses exercise) workouts)
        ]


viewSteps : List String -> Html msg
viewSteps steps =
    Html.ol [ Attr.class "flex flex-col gap-3 material-card rounded-card p-4" ]
        (List.indexedMap
            (\index step ->
                Html.li [ Attr.class "flex gap-3" ]
                    [ Html.span
                        [ Attr.class "flex size-6 shrink-0 items-center justify-center rounded-number bg-accent-soft text-detail font-strong text-accent"
                        , Attr.attribute "aria-hidden" "true"
                        ]
                        [ Html.text (String.fromInt (index + 1)) ]
                    , Html.span [] [ Html.text step ]
                    ]
            )
            steps
        )


viewEquipment : Links Route -> Exercise -> Html msg
viewEquipment links { equipment } =
    Html.div [ Attr.class "flex min-h-12 items-center justify-between gap-4 px-4" ]
        [ Html.span [ Attr.class "text-ink-soft" ] [ LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment" ]
        , Html.span [ Attr.class "text-right" ]
            [ Html.text
                (case equipment of
                    [] ->
                        "None"

                    needed ->
                        needed |> List.map Equipment.name |> String.join ", "
                )
            ]
        ]


viewVideos : Exercise -> Html msg
viewVideos exercise =
    Html.div [ Attr.class "px-4" ]
        [ Link.external { label = "Find videos on YouTube", href = videoSearch exercise } ]


viewUnlessEmpty : Html msg -> (List a -> Html msg) -> List a -> Html msg
viewUnlessEmpty title viewItems items =
    if List.isEmpty items then
        Html.text ""

    else
        Html.section [ Attr.class "flex flex-col gap-2" ]
            [ Html.h2 [ Attr.class "text-section" ] [ title ]
            , viewItems items
            ]


viewLinks : List Exercise -> Html msg
viewLinks =
    List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
        >> RowList.links


viewScalings : List String -> Html msg
viewScalings =
    List.map (\scaling -> Html.p [ Attr.class "px-4 py-3" ] [ Html.text (Exercise.scalingTitle scaling) ])
        >> RowList.view


viewWorkouts : List Workout -> Html msg
viewWorkouts =
    List.map (\workout -> { title = workout.name, detail = Workout.describeWithNeeds workout, href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
