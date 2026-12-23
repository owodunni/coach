module Workouts.Page exposing (viewBriefing, viewList)

import Exercises.Equipment as Equipment
import Html exposing (Html)
import Html.Attributes as Attr
import Route
import Timer.Format as Format
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Part as Part exposing (Part)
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
    [ [ Workout.describe workout ]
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
        [ Html.p [ Attr.class "font-semibold" ] [ Html.text (detail workout) ]
        , Html.div [ Attr.class "flex flex-col gap-8" ] (Workout.allParts workout |> List.map viewPart)
        , Button.primary { label = "Start the clock", onPress = onStart }
        ]


viewPart : Part -> Html msg
viewPart part =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        [ Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.h2 [ Attr.class "text-xl font-bold" ] [ Html.text (Part.kindName part.kind) ]
            , Html.p [ Attr.class "font-medium" ] [ Html.text (Format.describe part.format) ]
            , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Format.explain part.format) ]
            ]
        , part.movements
            |> List.map
                (\{ dose, exercise } ->
                    { title = String.trim (dose ++ " " ++ exercise.name)
                    , detail = exercise.summary
                    , href = Route.toHref (Route.Exercise exercise.id)
                    }
                )
            |> RowList.links
        ]
