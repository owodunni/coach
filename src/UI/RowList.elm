module UI.RowList exposing (amountLinks, amountLinksInCard, card, doneTag, fact, labelled, link, links, numbered, shortLink, view)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Icon as Icon


links : List { title : String, detail : String, href : String } -> Html msg
links =
    List.map link >> view


link : { title : String, detail : String, href : String } -> Html msg
link { title, detail, href } =
    viewLinkRow href [ viewName title detail ] []


{-| Keeps to one line for each text, for a long list.
-}
shortLink : { title : String, detail : String, tag : Maybe String, href : String } -> Html msg
shortLink { title, detail, tag, href } =
    viewLinkRow href
        [ Html.span [ Attr.class "truncate font-strong" ] [ Html.text title ]
        , Html.span [ Attr.class "truncate text-detail text-ink-soft" ] [ Html.text detail ]
        ]
        (case tag of
            Just text ->
                [ Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text text ] ]

            Nothing ->
                []
        )


card : { title : String, detail : String, isDone : Bool, href : Maybe String } -> Html msg
card { title, detail, isDone, href } =
    let
        ( look, tag ) =
            if isDone then
                ( Attr.class "bg-accent-soft", [ doneTag ] )

            else
                ( Attr.class "material-card", [] )
    in
    Html.div [ Attr.class "rounded-card", look ]
        [ case href of
            Just address ->
                viewLinkRow address [ viewName title detail ] tag

            Nothing ->
                Html.div [ rowPlace, Attr.class "pr-4" ] (viewTexts [ viewName title detail ] :: tag)
        ]


doneTag : Html msg
doneTag =
    Html.span [ Attr.class "flex shrink-0 items-center text-detail font-strong text-accent" ] [ Icon.check, Html.text "Done" ]


viewLinkRow : String -> List (Html msg) -> List (Html msg) -> Html msg
viewLinkRow href texts tag =
    Html.a [ Attr.href href, rowPlace, Attr.class "pr-2" ] (viewTexts texts :: tag ++ [ viewForward ])


rowPlace : Html.Attribute msg
rowPlace =
    Attr.class "flex min-h-14 items-center gap-2 py-2 pl-4"


viewTexts : List (Html msg) -> Html msg
viewTexts =
    Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]


viewForward : Html msg
viewForward =
    Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ]


{-| What something is called, and what it is.
-}
fact : { name : Html msg, value : Html msg } -> Html msg
fact { name, value } =
    Html.div [ Attr.class "flex min-h-12 items-center justify-between gap-4 px-4" ]
        [ Html.span [ Attr.class "text-ink-soft" ] [ name ]
        , Html.span [ Attr.class "min-w-0 break-words text-right" ] [ value ]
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


{-| For inside a card: the amounts line up with its title.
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
                        , viewForward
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


numbered : List (Html msg) -> Html msg
numbered steps =
    Html.ol [ Attr.class "flex flex-col gap-3 material-card rounded-card p-4" ]
        (List.indexedMap
            (\index step ->
                Html.li [ Attr.class "flex gap-3" ]
                    [ Html.span
                        [ Attr.class "flex size-6 shrink-0 items-center justify-center rounded-number bg-accent-soft text-detail font-strong text-accent"
                        , Attr.attribute "aria-hidden" "true"
                        ]
                        [ Html.text (String.fromInt (index + 1)) ]
                    , Html.div [] [ step ]
                    ]
            )
            steps
        )


labelled : List { label : Html msg, content : List (Html msg) } -> Html msg
labelled rows =
    Html.ul [ Attr.class "flex flex-col gap-1 text-lead" ]
        (List.map
            (\{ label, content } ->
                Html.li [] (Html.strong [] [ label ] :: Html.text " " :: content)
            )
            rows
        )
