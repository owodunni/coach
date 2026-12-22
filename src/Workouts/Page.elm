module Workouts.Page exposing (viewList, viewWorkout)

import Exercises.Equipment as Equipment
import Html exposing (Html)
import Html.Attributes as Attr
import Route
import Timer.Format as Format
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Library exposing (Library)
import Workouts.Workout as Workout exposing (Company(..), Workout)


viewList : Library -> Html msg
viewList library =
    Screen.view "Workouts"
        [ Button.link { label = "Import a workout", href = Route.toHref Route.Import }
        , library.workouts
            |> List.map (\{ id, workout } -> { title = workout.name, detail = detail workout, href = Route.toHref (Route.Workout id) })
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


{-| What a coach goes through at the whiteboard before the clock starts.
-}
viewWorkout : { onStart : msg } -> Workout -> Html msg
viewWorkout { onStart } workout =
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
