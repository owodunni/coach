module UI.CheckList exposing (Row, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Choice as Choice
import UI.Icon as Icon


type alias Row msg =
    { name : String
    , isChecked : Bool
    , onCheck : Bool -> msg
    , isStarred : Bool
    , onStar : msg
    }


type Check
    = Unchecked
    | PartlyChecked
    | Checked


{-| A card that unfolds to rows you can check and star. Its own box checks them all.
-}
view : { title : String, isOpen : Bool, onToggle : msg, onCheckAll : Bool -> msg } -> List (Row msg) -> Html msg
view { title, isOpen, onToggle, onCheckAll } rows =
    let
        checked : List (Row msg)
        checked =
            List.filter .isChecked rows

        check : Check
        check =
            if List.isEmpty checked then
                Unchecked

            else if List.length checked == List.length rows then
                Checked

            else
                PartlyChecked
    in
    Html.div [ Attr.class "flex flex-col separated material-outline rounded-card" ]
        (Html.div [ Attr.class "flex items-center" ]
            [ viewCheck [ Attr.attribute "aria-label" ("All " ++ String.toLower title), Attr.class "min-h-14 pr-3 pl-4" ]
                { check = check, onCheck = onCheckAll }
                []
            , Html.button
                [ Attr.type_ "button"
                , Attr.attribute "aria-expanded" (boolean isOpen)
                , Attr.class "flex min-h-14 min-w-0 flex-1 cursor-pointer items-center gap-2 py-2 pr-4 text-left"
                , Events.onClick onToggle
                ]
                [ Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]
                    [ Html.span [ Attr.class "font-strong" ] [ Html.text title ]
                    , Html.span [ Attr.class "truncate text-detail text-ink-soft" ] [ Html.text (summary check checked) ]
                    ]
                , Html.span [ Attr.class "text-ink-soft" ]
                    [ if isOpen then
                        Icon.fold

                      else
                        Icon.unfold
                    ]
                ]
            ]
            :: (if isOpen then
                    List.map viewRow rows

                else
                    []
               )
        )


summary : Check -> List (Row msg) -> String
summary check checked =
    case check of
        Unchecked ->
            "None yet"

        PartlyChecked ->
            checked |> List.map .name |> String.join ", "

        Checked ->
            "All"


viewRow : Row msg -> Html msg
viewRow { name, isChecked, onCheck, isStarred, onStar } =
    Html.div [ Attr.class "flex items-center" ]
        [ viewCheck [ Attr.class "min-h-12 min-w-0 flex-1 gap-3 pl-4 text-left" ]
            { check =
                if isChecked then
                    Checked

                else
                    Unchecked
            , onCheck = onCheck
            }
            [ Html.text name ]
        , Html.button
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
        ]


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
        (viewBox check :: label)


viewBox : Check -> Html msg
viewBox check =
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
