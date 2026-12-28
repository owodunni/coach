module UI.CheckList exposing (Group, Row, single, view, viewTogether)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Choice as Choice
import UI.Icon as Icon


type alias Row msg =
    { name : String
    , isChecked : Bool
    , onCheck : Bool -> msg
    , star : Maybe { isStarred : Bool, onStar : msg }
    }


single : { name : String, isChecked : Bool, onCheck : Bool -> msg } -> Html msg
single { name, isChecked, onCheck } =
    Html.div [ Attr.class "flex flex-col material-outline rounded-card" ]
        [ viewCheck [ Attr.class "min-h-14 gap-3 pl-4 text-left font-strong" ]
            { check = fromBool isChecked, onCheck = onCheck }
            [ Html.text name ]
        ]


type Check
    = Unchecked
    | PartlyChecked
    | Checked


type alias Group msg =
    { title : String, isUnfolded : Bool, onToggle : msg, rows : List (Row msg) }


view : { onCheckAll : Bool -> msg } -> Group msg -> Html msg
view { onCheckAll } group =
    viewCard
        (Html.div [ Attr.class "flex items-center" ]
            [ viewCheck [ Attr.attribute "aria-label" ("All " ++ String.toLower group.title), Attr.class "min-h-14 pl-4" ]
                { check = checkOf group.rows, onCheck = onCheckAll }
                []
            , viewTitle group
            ]
            :: viewUnfolded group
        )


viewTogether : List (Group msg) -> Html msg
viewTogether =
    List.concatMap (\group -> viewTitle group :: viewUnfolded group) >> viewCard


viewCard : List (Html msg) -> Html msg
viewCard =
    Html.div [ Attr.class "flex flex-col separated-rows material-outline rounded-card" ]


viewTitle : Group msg -> Html msg
viewTitle { title, isUnfolded, onToggle, rows } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-expanded" (boolean isUnfolded)
        , Attr.class "flex min-h-12 min-w-0 flex-1 cursor-pointer items-center gap-2 px-4 py-2 text-left"
        , Events.onClick onToggle
        ]
        [ Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]
            [ Html.span [ Attr.class "font-strong" ] [ Html.text title ]
            , if List.any .isChecked rows then
                Html.span [ Attr.class "truncate text-detail text-ink-soft" ] [ Html.text (summary rows) ]

              else
                Html.text ""
            ]
        , Html.span [ Attr.class "text-ink-soft" ]
            [ if isUnfolded then
                Icon.fold

              else
                Icon.unfold
            ]
        ]


viewUnfolded : Group msg -> List (Html msg)
viewUnfolded { isUnfolded, rows } =
    if isUnfolded then
        List.map viewRow rows

    else
        []


checkOf : List (Row msg) -> Check
checkOf rows =
    if List.all .isChecked rows then
        Checked

    else if List.any .isChecked rows then
        PartlyChecked

    else
        Unchecked


summary : List (Row msg) -> String
summary rows =
    if checkOf rows == Checked then
        "All"

    else
        rows |> List.filter .isChecked |> List.map .name |> String.join ", "


viewRow : Row msg -> Html msg
viewRow { name, isChecked, onCheck, star } =
    Html.div [ Attr.class "flex items-center" ]
        [ viewCheck [ Attr.class "min-h-12 min-w-0 flex-1 gap-3 pl-4 text-left" ]
            { check = fromBool isChecked
            , onCheck = onCheck
            }
            [ Html.text name ]
        , star |> Maybe.map (viewStar name) |> Maybe.withDefault (Html.text "")
        ]


viewStar : String -> { isStarred : Bool, onStar : msg } -> Html msg
viewStar name { isStarred, onStar } =
    Html.button
        [ Attr.type_ "button"
        , Attr.attribute "aria-label" ("Favourite: " ++ name)
        , Choice.pressed isStarred
        , Attr.class "mr-1 flex size-12 shrink-0 cursor-pointer items-center justify-center"
        , Attr.class
            (if isStarred then
                "text-accent"

             else
                "text-ink-soft"
            )
        , Events.onClick onStar
        ]
        [ if isStarred then
            Icon.starred

          else
            Icon.star
        ]


fromBool : Bool -> Check
fromBool isChecked =
    if isChecked then
        Checked

    else
        Unchecked


viewCheck : List (Html.Attribute msg) -> { check : Check, onCheck : Bool -> msg } -> List (Html msg) -> Html msg
viewCheck attributes { check, onCheck } label =
    Html.button
        (Attr.type_ "button"
            :: Attr.attribute "role" "checkbox"
            :: Attr.attribute "aria-checked"
                (case check of
                    Unchecked ->
                        "false"

                    PartlyChecked ->
                        "mixed"

                    Checked ->
                        "true"
                )
            :: Attr.class "flex cursor-pointer items-center"
            :: Events.onClick (onCheck (check /= Checked))
            :: attributes
        )
        (viewMark check :: label)


viewMark : Check -> Html msg
viewMark check =
    Html.span
        [ Attr.class "flex size-6 shrink-0 items-center justify-center rounded-check"
        , Attr.class
            (if check == Unchecked then
                "material-unchecked"

             else
                "material-chosen"
            )
        ]
        [ case check of
            Unchecked ->
                Html.text ""

            PartlyChecked ->
                Icon.less

            Checked ->
                Icon.check
        ]


boolean : Bool -> String
boolean value =
    if value then
        "true"

    else
        "false"
