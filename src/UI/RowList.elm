module UI.RowList exposing (amounts, labelled, link, links, view)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Icon as Icon


links : List { title : String, detail : String, href : String } -> Html msg
links =
    List.map link >> view


link : { title : String, detail : String, href : String } -> Html msg
link { title, detail, href } =
    Html.a [ Attr.href href, Attr.class "flex min-h-14 items-center gap-2 py-2 pr-2 pl-4" ]
        [ Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]
            [ Html.span [ Attr.class "font-strong" ] [ Html.text title ]
            , Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text detail ]
            ]
        , Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ]
        ]


view : List (Html msg) -> Html msg
view rows =
    Html.ul [ Attr.class "flex flex-col separated material-card rounded-card" ]
        (List.map (\row -> Html.li [] [ row ]) rows)


amounts : List ( String, String ) -> Html msg
amounts =
    List.map (\( amount, name ) -> { label = Html.text amount, content = [ Html.text name ] }) >> labelled


labelled : List { label : Html msg, content : List (Html msg) } -> Html msg
labelled rows =
    Html.ul [ Attr.class "flex flex-col gap-1 text-lead" ]
        (List.map
            (\{ label, content } ->
                Html.li [] (Html.strong [] [ label ] :: Html.text " " :: content)
            )
            rows
        )
