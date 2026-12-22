module Workouts.Page exposing (viewBriefing, viewList)

import Exercises.Equipment as Equipment
import Html exposing (Html)
import Html.Attributes as Attr
import Route
import Timer.Format as Format
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Workout as Workout exposing (Company(..), Workout)


viewList : List Workout -> Html msg
viewList workouts =
    Screen.view "Workouts"
        [ Button.link { label = "Import a workout", href = Route.toHref Route.Import }
        , workouts
            |> List.map (\workout -> { title = workout.name, detail = detail workout, href = Route.toHref (Route.Workout workout.id) })
            |> RowList.links
        ]


detail : Workout -> String
detail workout =
    [ [ Format.describe workout.format ]
    , List.map Equipment.name (Workout.equipment workout)
    , case workout.company of
        Solo ->
            []

        WithPartner ->
            [ "With a partner" ]
    ]
        |> List.concat
        |> String.join " · "


viewBriefing : { onStart : msg } -> Workout -> Html msg
viewBriefing { onStart } workout =
    Screen.view workout.name
        [ Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.p [ Attr.class "font-semibold" ] [ Html.text (detail workout) ]
            , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Format.explain workout.format) ]
            ]
        , workout.movements
            |> List.map
                (\{ dose, exercise } ->
                    { title = String.trim (dose ++ " " ++ exercise.name)
                    , detail = exercise.summary
                    , href = Route.toHref (Route.Exercise exercise.id)
                    }
                )
            |> RowList.links
        , Button.primary { label = "Start the clock", onPress = onStart }
        ]
