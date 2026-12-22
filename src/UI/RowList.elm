module UI.RowList exposing (links, pairs)

import Html exposing (Html)
import Html.Attributes as Attr


{-| Rows that each lead to a screen of their own.
-}
links : List { title : String, detail : String, href : String } -> Html msg
links rows =
    Html.ul [ Attr.class "flex flex-col gap-3" ]
        (List.map
            (\{ title, detail, href } ->
                Html.li []
                    [ Html.a [ Attr.href href, Attr.class "flex min-h-11 flex-col gap-1 rounded-lg border border-line bg-card p-4" ]
                        [ Html.span [ Attr.class "font-semibold" ] [ Html.text title ]
                        , Html.span [ Attr.class "text-sm text-ink-soft" ] [ Html.text detail ]
                        ]
                    ]
            )
            rows
        )


{-| Lines with an amount in bold before what it is an amount of.
-}
pairs : List ( String, String ) -> Html msg
pairs rows =
    Html.ul [ Attr.class "flex flex-col gap-1 text-lg" ]
        (List.map
            (\( amount, name ) ->
                Html.li []
                    [ Html.strong [] [ Html.text amount ]
                    , Html.text (" " ++ name)
                    ]
            )
            rows
        )
