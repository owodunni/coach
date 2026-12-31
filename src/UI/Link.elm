module UI.Link exposing (external, icon, name, quiet)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Icon as Icon


{-| Opens in the browser instead of the app.
-}
external : { label : String, href : String } -> Html msg
external { label, href } =
    Html.a
        [ Attr.href href
        , Attr.target "_blank"
        , Attr.rel "noreferrer"
        , Attr.class "flex min-h-11 items-center link-action"
        ]
        [ Html.text label ]


{-| Looks like `Button.quiet`, beside a wide button.
-}
quiet : { label : String, href : String } -> Html msg
quiet { label, href } =
    Html.a
        [ Attr.href href
        , Attr.class "flex min-h-control shrink-0 items-center rounded-button px-4 text-button text-accent"
        ]
        [ Html.text label ]


icon : { label : String, icon : Html msg, href : String } -> Html msg
icon link =
    Html.a
        [ Attr.href link.href
        , Attr.attribute "aria-label" link.label
        , Attr.class "flex size-11 shrink-0 items-center justify-center rounded-button"
        ]
        [ link.icon ]


{-| For the title of a part of a card that has a screen of its own. The arrow stays with the last word.
-}
name : { name : String, href : String } -> Html msg
name link =
    let
        ( lastWord, wordsBefore ) =
            case String.words link.name |> List.reverse of
                last :: before ->
                    ( last, List.reverse before )

                [] ->
                    ( "", [] )
    in
    Html.a [ Attr.href link.href, Attr.class "block py-2.5" ]
        [ Html.text (wordsBefore |> List.map (\word -> word ++ " ") |> String.concat)
        , Html.span [ Attr.class "inline-flex items-center" ]
            [ Html.text lastWord
            , Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ]
            ]
        ]
