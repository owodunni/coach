module UI.Choice exposing (Chip, Option, pressed, view, viewChips, viewSeveral, viewTitled)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Icon as Icon


type alias Option msg =
    { label : String, chosen : Bool, onPress : msg }


view : { title : Html msg, meaning : String, options : List (Option msg) } -> Html msg
view choice =
    viewTitled choice (viewOptions choice.options)


viewSeveral : { title : Html msg, meaning : String, options : List (Option msg) } -> Html msg
viewSeveral choice =
    viewTitled choice (Html.div [ Attr.class "flex flex-wrap gap-2" ] (List.map viewAddable choice.options))


viewTitled : { choice | title : Html msg, meaning : String } -> Html msg -> Html msg
viewTitled { title, meaning } choices =
    Html.fieldset [ Attr.class "min-w-0" ]
        [ Html.legend [ Attr.class "mb-3 flex w-full flex-wrap items-baseline justify-between gap-x-3" ]
            [ Html.span [ Attr.class "font-label" ] [ title ]
            , Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text meaning ]
            ]
        , choices
        ]


type alias Chip msg =
    { label : String, icon : Maybe (Html msg), chosen : Bool, onPress : msg }


viewChips : { label : String, chips : List (Chip msg) } -> Html msg
viewChips { label, chips } =
    Html.div
        [ Attr.attribute "role" "group"
        , Attr.attribute "aria-label" label
        , Attr.class "-mx-4 -my-2 flex gap-2 scroll-px-4 overflow-x-auto px-4 py-2 whitespace-nowrap starts-at-chosen"
        ]
        (List.map viewChip chips)


viewChip : Chip msg -> Html msg
viewChip ({ label, icon } as chip) =
    viewButton (Attr.class "material-control")
        [ Attr.class "flex shrink-0 items-center gap-2 rounded-choice px-4" ]
        chip
        [ Maybe.withDefault (Html.text "") icon, Html.text label ]


viewOptions : List (Option msg) -> Html msg
viewOptions options =
    Html.div
        [ Attr.class
            (if fitsOneLine (List.map .label options) then
                "segments"

             else
                "flex flex-wrap gap-2"
            )
        ]
        (List.map viewOption options)


{-| On the narrowest phone, with every option as wide as the longest.
-}
fitsOneLine : List String -> Bool
fitsOneLine labels =
    List.length labels * (labels |> List.map String.length |> List.maximum |> Maybe.withDefault 0) <= 36


viewOption : Option msg -> Html msg
viewOption ({ label } as option) =
    viewButton (Attr.class "material-control") [ Attr.class "rounded-choice px-4" ] option [ Html.text label ]


viewAddable : Option msg -> Html msg
viewAddable ({ label, chosen } as option) =
    viewButton (Attr.class "material-addable")
        [ Attr.class "flex items-center gap-1 rounded-addable pr-4 pl-2" ]
        option
        [ if chosen then
            Icon.check

          else
            Icon.add
        , Html.text label
        ]


viewButton : Html.Attribute msg -> List (Html.Attribute msg) -> { option | chosen : Bool, onPress : msg } -> List (Html msg) -> Html msg
viewButton unchosen attributes { chosen, onPress } =
    Html.button
        (Attr.type_ "button"
            :: pressed chosen
            :: Attr.class "min-h-11 min-w-11 cursor-pointer py-2"
            :: (if chosen then
                    Attr.class "material-chosen"

                else
                    unchosen
               )
            :: Events.onClick onPress
            :: attributes
        )


{-| Tells a screen reader whether a button is switched on.
-}
pressed : Bool -> Html.Attribute msg
pressed isOn =
    Attr.attribute "aria-pressed"
        (if isOn then
            "true"

         else
            "false"
        )
