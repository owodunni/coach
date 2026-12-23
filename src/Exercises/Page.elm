module Exercises.Page exposing (viewExercise, viewList)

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


viewList : Links Route -> List Exercise -> Html msg
viewList links exercises =
    Screen.view (LinkedText.viewWord links (Word.definition Glossary.exercise) "Exercises")
        [ exercises |> List.sortBy .name |> viewLinks ]


viewLinks : List Exercise -> Html msg
viewLinks =
    List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
        >> RowList.links


viewExercise : Links Route -> Exercise -> Html msg
viewExercise links exercise =
    Screen.view (Html.text exercise.name)
        [ Html.p [] [ Html.text exercise.summary ]
        , Html.ol [ Attr.class "flex list-decimal flex-col gap-2 pl-6" ]
            (List.map (\step -> Html.li [] [ Html.text step ]) exercise.steps)
        , Html.p [ Attr.class "text-ink-soft" ]
            (LinkedText.view links
                ("Equipment: "
                    ++ (case exercise.equipment of
                            [] ->
                                "none"

                            needed ->
                                needed |> List.map Equipment.name |> String.join ", "
                       )
                )
            )
        , Link.external { label = "Find videos on YouTube", href = videoSearch exercise }
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.skill) "Skills to practise first") viewLinks (Exercise.skills exercise)
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.scaling) "Make it easier") viewScalings exercise.scalings
        , viewUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.substitute) "Without the equipment") viewLinks (Exercise.substitutes exercise)
        ]


viewUnlessEmpty : Html msg -> (List a -> Html msg) -> List a -> Html msg
viewUnlessEmpty title viewItems items =
    if List.isEmpty items then
        Html.text ""

    else
        Html.section [ Attr.class "flex flex-col gap-3" ]
            [ Html.h2 [ Attr.class "text-xl font-bold" ] [ title ]
            , viewItems items
            ]


viewScalings : List String -> Html msg
viewScalings scalings =
    Html.ul [ Attr.class "flex list-disc flex-col gap-2 pl-6" ]
        (List.map (\scaling -> Html.li [] [ Html.text (Exercise.scalingTitle scaling) ]) scalings)


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
