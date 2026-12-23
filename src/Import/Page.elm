module Import.Page exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.Screen as Screen
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)


view : Links Route -> Html msg
view links =
    Screen.view (Html.text "Import a workout")
        [ Screen.message (LinkedText.view links "Coming later: paste the workout from your box and run it here.")
        , Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.label [ Attr.for "board", Attr.class "font-medium" ] [ Html.text "Workout from your box" ]
            , Html.textarea
                [ Attr.id "board"
                , Attr.rows 8
                , Attr.placeholder "AMRAP 12\n10 burpees\n15 air squats"
                , Attr.disabled True
                , Attr.class "rounded-lg border border-line bg-card p-3 placeholder:text-ink-soft disabled:opacity-50"
                ]
                []
            ]
        , Button.disabled "Import"
        ]
