module Welcome.Page exposing (view)

{-| What the athlete sees the first time that the app starts.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


view : Links Route -> { equipmentChoices : Html msg, onDone : msg } -> Html msg
view links { equipmentChoices, onDone } =
    Screen.viewWithActions [ Button.primary { label = "Show today’s workout", onPress = onDone } ]
        (Html.text "Welcome to Coach")
        [ Html.p [ Attr.class "text-lead" ]
            (LinkedText.view links "Train as in a CrossFit box, at home and with the equipment you have.")
        , RowList.numbered
            ([ "Open the app, and a workout for today is ready."
             , "Read the briefing first. It shows what you will do, and how to do every exercise."
             , "Start the clock. You can read it from across the room, and it beeps when it is time to work or to rest."
             ]
                |> List.map (LinkedText.view links >> Html.span [])
            )
        , Screen.section (LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment you have")
            (Html.div [ Attr.class "flex flex-col gap-3" ]
                [ Html.p []
                    (LinkedText.view links "Check what you have, and you get workouts that you can do with it. If you have nothing, go on without. You find this list again in the settings.")
                , equipmentChoices
                ]
            )
        ]
