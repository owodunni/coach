module UI.RowList exposing (amounts, link, links, view)

import Html exposing (Html)
import Html.Attributes as Attr


links : List { title : String, detail : String, href : String } -> Html msg
links =
    List.map link >> view


link : { title : String, detail : String, href : String } -> Html msg
link { title, detail, href } =
    Html.a [ Attr.href href, Attr.class "flex min-h-11 flex-col gap-1 rounded-lg border border-line bg-card p-4" ]
        [ Html.span [ Attr.class "font-semibold" ] [ Html.text title ]
        , Html.span [ Attr.class "text-sm text-ink-soft" ] [ Html.text detail ]
        ]


view : List (Html msg) -> Html msg
view rows =
    Html.ul [ Attr.class "flex flex-col gap-3" ]
        (List.map (\row -> Html.li [] [ row ]) rows)


amounts : List ( String, String ) -> Html msg
amounts rows =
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
