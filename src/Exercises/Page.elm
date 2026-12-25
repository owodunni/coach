module Exercises.Page exposing (view)

import Exercises.Exercise as Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Route exposing (Route)
import Sentence
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Url.Builder
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Workout as Workout exposing (Workout)


view : Links Route -> { shown | exercises : List Exercise, workouts : List Workout } -> Exercise -> Html msg
view links { exercises, workouts } exercise =
    Screen.view (Screen.titleBesideAction exercise.name)
        [ Html.p [] [ Html.text exercise.summary ]
        , RowList.numbered (List.map Html.text exercise.steps)
        , RowList.view [ viewEquipment links exercise, viewVideos exercise ]
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.skill) "Skills to practise first") viewLinks (Exercise.skills exercise)
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.scaling) "Make it easier") viewScalings exercise.scalings
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.substitute) "Do this instead") viewSubstitutes (Exercise.substitutes exercises exercise)
        , Screen.sectionUnlessEmpty (LinkedText.viewWord links (Word.definition Glossary.workout) "Workouts with it") viewWorkouts (List.filter (Workout.uses exercise) workouts)
        ]


viewEquipment : Links Route -> Exercise -> Html msg
viewEquipment links { equipment } =
    RowList.fact
        { name = LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment"
        , value =
            Html.text
                (case equipment of
                    [] ->
                        "None"

                    needed ->
                        needed |> List.map .name |> String.join ", "
                )
        }


viewVideos : Exercise -> Html msg
viewVideos exercise =
    Html.div [ Attr.class "px-4" ]
        [ Link.external { label = "Find videos on YouTube", href = videoSearch exercise } ]


viewLinks : List Exercise -> Html msg
viewLinks =
    List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
        >> RowList.links


viewSubstitutes : List ( Float, Exercise ) -> Html msg
viewSubstitutes =
    List.map (\(( _, { id, summary } ) as substitute) -> { title = Exercise.substituteName substitute, detail = summary, href = Route.toHref (Route.Exercise id) })
        >> RowList.links


viewScalings : List String -> Html msg
viewScalings =
    List.map (\scaling -> Html.p [ Attr.class "px-4 py-3" ] [ Html.text (Sentence.capitalized scaling) ])
        >> RowList.view


viewWorkouts : List Workout -> Html msg
viewWorkouts =
    List.map (\workout -> { title = workout.name, detail = Own.sayWhenOwn workout (Workout.describeWithNeeds workout), href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
