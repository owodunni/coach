module UI.RowList exposing (amountLinks, amountLinksInCard, labelled, link, links, shortLink, view)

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


{-| Keeps to one line for each text, for a long list. The tag can be empty.
-}
shortLink : { title : String, detail : String, tag : String, href : String } -> Html msg
shortLink { title, detail, tag, href } =
    Html.a [ Attr.href href, Attr.class "flex min-h-14 items-center gap-2 py-2 pr-2 pl-4" ]
        [ Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]
            [ Html.span [ Attr.class "truncate font-strong" ] [ Html.text title ]
            , Html.span [ Attr.class "truncate text-detail text-ink-soft" ] [ Html.text detail ]
            ]
        , Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text tag ]
        , Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ]
        ]


view : List (Html msg) -> Html msg
view rows =
    Html.ul [ Attr.class "flex flex-col separated material-card rounded-card" ]
        (List.map (\row -> Html.li [] [ row ]) rows)


{-| Every amount is as wide as the widest, so that the names line up.
-}
amountLinks : List { amount : String, name : String, detail : String, href : String } -> Html msg
amountLinks =
    viewAmountLinks (Attr.class "material-card rounded-card")


{-| Inside a card, with the amounts below its title.
-}
amountLinksInCard : List { amount : String, name : String, detail : String, href : String } -> Html msg
amountLinksInCard =
    viewAmountLinks (Attr.class "-mx-2")


viewAmountLinks : Html.Attribute msg -> List { amount : String, name : String, detail : String, href : String } -> Html msg
viewAmountLinks place rows =
    Html.ul [ Attr.class "amount-rows separated", place ]
        (List.map
            (\{ amount, name, detail, href } ->
                Html.li [ Attr.class "amount-row" ]
                    [ Html.a [ Attr.href href, Attr.class "amount-row min-h-12 items-center px-2 py-1.5" ]
                        [ viewAmount amount
                        , viewName name detail
                        , Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ]
                        ]
                    ]
            )
            rows
        )


viewAmount : String -> Html msg
viewAmount amount =
    Html.span [ Attr.class "flex min-h-8 min-w-12 items-center justify-center rounded-badge bg-accent-soft px-2 text-center text-amount text-accent" ]
        [ Html.text amount ]


viewName : String -> String -> Html msg
viewName name detail =
    Html.span [ Attr.class "flex min-w-0 flex-col" ]
        [ Html.span [ Attr.class "font-strong" ] [ Html.text name ]
        , if detail == "" then
            Html.text ""

          else
            Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text detail ]
        ]


labelled : List { label : Html msg, content : List (Html msg) } -> Html msg
labelled rows =
    Html.ul [ Attr.class "flex flex-col gap-1 text-lead" ]
        (List.map
            (\{ label, content } ->
                Html.li [] (Html.strong [] [ label ] :: Html.text " " :: content)
            )
            rows
        )
