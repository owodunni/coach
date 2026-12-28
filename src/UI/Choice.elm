module UI.Choice exposing (Chip, Option, pressed, view, viewChips, viewExplained, viewSeveral, viewTitled)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events


type alias Option msg =
    { label : String, chosen : Bool, onPress : msg }


view : { title : Html msg, options : List (Option msg) } -> Html msg
view { title, options } =
    viewTitled title (viewOptions options)


{-| The meaning says what you get for what is chosen. Keep it short enough to fit beside the title on the narrowest
phone, so that nothing moves when it changes.
-}
viewExplained : { title : Html msg, meaning : String, options : List (Option msg) } -> Html msg
viewExplained { title, meaning, options } =
    viewWithLegend [ Attr.class "flex w-full items-baseline justify-between gap-3" ]
        [ Html.span [] [ title ], Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text meaning ] ]
        (viewOptions options)


viewSeveral : { title : Html msg, options : List (Option msg) } -> Html msg
viewSeveral { title, options } =
    viewTitled title (viewWrapped options)


viewOptions : List (Option msg) -> Html msg
viewOptions options =
    if fitsOneLine (List.map .label options) then
        Html.div [ Attr.class "segments" ] (List.map viewSegment options)

    else
        viewWrapped options


viewWrapped : List (Option msg) -> Html msg
viewWrapped options =
    options
        |> List.map (\{ label, chosen, onPress } -> viewChip { label = label, icon = Nothing, chosen = chosen, onPress = onPress })
        |> Html.div [ Attr.class "flex flex-wrap gap-x-2 gap-y-3" ]


viewTitled : Html msg -> Html msg -> Html msg
viewTitled title =
    viewWithLegend [] [ title ]


viewWithLegend : List (Html.Attribute msg) -> List (Html msg) -> Html msg -> Html msg
viewWithLegend attributes legend choices =
    Html.fieldset [ Attr.class "min-w-0" ]
        [ Html.legend (Attr.class "mb-2 font-label" :: attributes) legend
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
viewChip ({ label } as chip) =
    case chip.icon of
        Just icon ->
            viewButton [ Attr.class "min-h-8 shrink-0 rounded-choice pr-3 pl-2" ] chip [ icon, Html.text label ]

        Nothing ->
            viewButton [ Attr.class "min-h-8 shrink-0 rounded-choice px-3" ] chip [ Html.text label ]


{-| On the narrowest phone, with every option as wide as the longest.
-}
fitsOneLine : List String -> Bool
fitsOneLine labels =
    List.length labels * (20 + 7 * (labels |> List.map String.length |> List.maximum |> Maybe.withDefault 0)) <= 288


viewSegment : Option msg -> Html msg
viewSegment ({ label } as option) =
    viewButton [ Attr.class "min-h-10 flex-1 justify-center px-2" ] option [ Html.text label ]


viewButton : List (Html.Attribute msg) -> { option | chosen : Bool, onPress : msg } -> List (Html msg) -> Html msg
viewButton attributes { chosen, onPress } =
    Html.button
        (Attr.type_ "button"
            :: pressed chosen
            :: Attr.class "flex cursor-pointer items-center gap-1 text-choice touch-target small-icons"
            :: Attr.class
                (if chosen then
                    "material-option-chosen"

                 else
                    "material-option"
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
