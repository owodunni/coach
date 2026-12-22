module Exercises.Page exposing (viewExercise, viewList)

import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Route
import UI.RowList as RowList
import UI.Screen as Screen
import Url.Builder


viewList : List Exercise -> Html msg
viewList exercises =
    Screen.view "Exercises"
        [ exercises
            |> List.sortBy .name
            |> List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
            |> RowList.links
        ]


viewExercise : Exercise -> Html msg
viewExercise exercise =
    Screen.view exercise.name
        [ Html.p [] [ Html.text exercise.summary ]
        , Html.ol [ Attr.class "flex list-decimal flex-col gap-2 pl-6" ]
            (List.map (\step -> Html.li [] [ Html.text step ]) exercise.steps)
        , Html.p [ Attr.class "text-ink-soft" ]
            [ Html.text
                ("Equipment: "
                    ++ (case exercise.equipment of
                            [] ->
                                "none"

                            needed ->
                                needed |> List.map Equipment.name |> String.join ", "
                       )
                )
            ]
        , Html.a
            [ Attr.href (videoSearch exercise)
            , Attr.target "_blank"
            , Attr.rel "noreferrer"
            , Attr.class "flex min-h-11 items-center font-semibold text-accent underline"
            ]
            [ Html.text "Find videos on YouTube" ]
        ]


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
