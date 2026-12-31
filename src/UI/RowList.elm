module UI.RowList exposing (AmountLink, adding, addingButton, amountLinks, button, buttonWithArrow, card, doneTag, fact, keyed, labelled, link, linkWithArrow, links, long, nearEnd, numbered, plain, plainWithTag, rowsAtOnce, shortLink, shortPlain, view, withAction)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Html.Keyed as Keyed
import Html.Lazy
import Json.Decode as Decode
import UI.Icon as Icon
import UI.Optional as Optional


links : List { title : String, detail : String, href : String } -> Html msg
links =
    List.map link >> view


link : { title : String, detail : String, href : String } -> Html msg
link { title, detail, href } =
    viewLinkRow href [ viewName title detail ] []


linkWithArrow : { title : String, detail : String, href : String } -> Html msg
linkWithArrow { title, detail, href } =
    viewLinkRow href [ viewName title detail ] [ viewArrow ]


{-| Looks the same, for when more has to happen than following a link.
-}
buttonWithArrow : { title : String, detail : String, onPress : msg } -> Html msg
buttonWithArrow { title, detail, onPress } =
    Html.button
        [ Attr.type_ "button", Events.onClick onPress, rowPlace, Attr.class "w-full cursor-pointer pr-4 text-left" ]
        [ viewTexts [ viewName title detail ], viewArrow ]


viewArrow : Html msg
viewArrow =
    Html.span [ Attr.class "-mr-2 text-ink-soft" ] [ Icon.forward ]


{-| A card that leads to where you can add something.
-}
adding : { title : String, detail : String, href : String } -> Html msg
adding { title, detail, href } =
    viewAdding Html.a [ Attr.href href ] title detail


addingButton : { title : String, detail : String, onPress : msg } -> Html msg
addingButton { title, detail, onPress } =
    viewAdding Html.button [ Attr.type_ "button", Events.onClick onPress, Attr.class "w-full cursor-pointer text-left" ] title detail


viewAdding : (List (Html.Attribute msg) -> List (Html msg) -> Html msg) -> List (Html.Attribute msg) -> String -> String -> Html msg
viewAdding element attributes title detail =
    element (rowPlace :: Attr.class "material-card rounded-card pr-4" :: attributes)
        [ viewTexts [ viewName title detail ], Html.span [ Attr.class "text-icon text-accent" ] [ Icon.more ] ]


{-| Keeps to one line for each text, for a long list.
-}
shortLink : { title : String, detail : String, href : String } -> Html msg
shortLink { title, detail, href } =
    viewLinkRow href (viewShort title detail) []


{-| Looks the same, for when it leads nowhere.
-}
shortPlain : { title : String, detail : String } -> Html msg
shortPlain { title, detail } =
    Html.div [ rowPlace ] [ viewTexts (viewShort title detail) ]


viewShort : String -> String -> List (Html msg)
viewShort title detail =
    [ Html.span [ Attr.class "truncate font-strong" ] [ Html.text title ]
    , Html.span [ Attr.class "truncate text-detail text-ink-soft" ] [ Html.text detail ]
    ]


{-| The results go between its title and its detail, a line for each.
-}
card : { title : String, results : List String, detail : String, isDone : Bool, href : Maybe String } -> Html msg
card { title, results, detail, isDone, href } =
    let
        texts : List (Html msg)
        texts =
            Html.span [ Attr.class "font-strong" ] [ Html.text title ]
                :: List.map (\result -> Html.span [] [ Html.text result ]) results
                ++ [ viewDetail detail ]

        ( look, tag ) =
            if isDone then
                ( Attr.class "bg-accent-soft", [ doneTag ] )

            else
                ( Attr.class "material-card", [] )
    in
    Html.div [ Attr.class "rounded-card", look ]
        [ case href of
            Just address ->
                viewLinkRow address texts tag

            Nothing ->
                Html.div [ rowPlace, Attr.class "pr-4" ] (viewTexts texts :: tag)
        ]


{-| It leads nowhere, such as when it only has an action.
-}
plain : { title : String, detail : String } -> Html msg
plain { title, detail } =
    Html.div [ rowPlace ] [ viewTexts [ viewName title detail ] ]


doneTag : Html msg
doneTag =
    viewTag [ Icon.check, Html.text "Done" ]


{-| It leads nowhere and has no action. The tag is for one that stands out, and says why.
-}
plainWithTag : Maybe String -> { title : String, detail : String } -> Html msg
plainWithTag tag row =
    Html.div [ Attr.class "flex items-center gap-2 pr-4" ]
        [ Html.div [ Attr.class "min-w-0 flex-1" ] [ plain row ], tag |> Optional.view (\text -> viewTag [ Html.text text ]) ]


viewTag : List (Html msg) -> Html msg
viewTag =
    Html.span [ Attr.class "flex shrink-0 items-center text-detail font-strong text-accent" ]


viewLinkRow : String -> List (Html msg) -> List (Html msg) -> Html msg
viewLinkRow href texts end =
    Html.a [ Attr.href href, rowPlace, Attr.class "pr-4" ] (viewTexts texts :: end)


rowPlace : Html.Attribute msg
rowPlace =
    Attr.class "flex min-h-14 items-center gap-2 py-2 pl-4"


viewTexts : List (Html msg) -> Html msg
viewTexts =
    Html.span [ Attr.class "flex min-w-0 flex-1 flex-col" ]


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
    Html.ul [ rowsLook ] (List.map (\row -> Html.li [] [ row ]) rows)


rowsLook : Html.Attribute msg
rowsLook =
    Attr.class "flex flex-col separated-rows material-card rounded-card"


{-| It draws only the first ones, and asks for more when you come near the end of those.
-}
long : { drawn : Int, onNearEnd : msg, toKey : item -> String, viewItem : item -> Html msg } -> List item -> Html msg
long { drawn, onNearEnd, toKey, viewItem } items =
    Html.div []
        [ keyed { toKey = toKey, viewItem = viewItem } (List.take drawn items)
        , Optional.unless (List.isEmpty (List.drop drawn items))
            (nearEnd { drawn = drawn, onNear = onNearEnd })
        ]


{-| More than fit on a screen.
-}
rowsAtOnce : Int
rowsAtOnce =
    50


{-| A row is only drawn again when its item changes, so give it a `viewItem` from the top level, or one that
is lazy itself, and items that stay the same values in memory.
-}
keyed : { toKey : item -> String, viewItem : item -> Html msg } -> List item -> Html msg
keyed { toKey, viewItem } items =
    Keyed.ul [ rowsLook ] (List.map (\item -> ( toKey item, Html.Lazy.lazy2 viewListItem viewItem item )) items)


{-| It tells only once, so every time there are more rows it is a new one.
-}
nearEnd : { drawn : Int, onNear : msg } -> Html msg
nearEnd { drawn, onNear } =
    Keyed.node "div" [] [ ( String.fromInt drawn, Html.node "near-end" [ Attr.class "block", Events.on "nearend" (Decode.succeed onNear) ] [] ) ]


viewListItem : (item -> Html msg) -> item -> Html msg
viewListItem viewItem item =
    Html.li [] [ viewItem item ]


button : { title : String, detail : String, action : String, for : String, onPress : msg } -> Html msg
button { title, detail, action, for, onPress } =
    Html.button
        [ Attr.type_ "button"
        , Events.onClick onPress
        , Attr.attribute "aria-label" (action ++ " " ++ for)
        , rowPlace
        , Attr.class "w-full cursor-pointer pr-4 text-left"
        ]
        [ viewTexts [ viewName title detail ]
        , Html.span [ Attr.class "shrink-0 text-button text-accent" ] [ Html.text action ]
        ]


withAction : Html msg -> Html msg -> Html msg
withAction action row =
    Html.div [ Attr.class "flex items-center gap-1 pr-2" ]
        [ Html.div [ Attr.class "min-w-0 flex-1" ] [ row ], action ]


type alias AmountLink msg =
    { amount : String
    , name : String
    , detail : String
    , href : String
    , undo : Maybe (Html msg)
    , action : Html msg
    }


{-| For inside a card. Every amount is as wide as the widest, so that the names line up, and
the amounts line up with the title of the card. So does a name without an amount.
-}
amountLinks : List (AmountLink msg) -> Html msg
amountLinks rows =
    Html.ul [ Attr.class "amount-rows -mx-2 separated" ]
        (List.map
            (\{ amount, name, detail, href, undo, action } ->
                Html.li [ Attr.class "amount-row items-center" ]
                    [ Html.a [ Attr.href href, Attr.class "amount-row-link min-h-12 items-center py-1.5 pl-2" ]
                        (viewAmountAndName amount name detail)
                    , Html.div [ Attr.class "flex justify-end" ] [ Optional.view identity undo, action ]
                    ]
            )
            rows
        )


viewAmountAndName : String -> String -> String -> List (Html msg)
viewAmountAndName amount name detail =
    if amount == "" then
        [ Html.span [ Attr.class "col-span-full" ] [ viewName name detail ] ]

    else
        [ viewAmount amount, viewName name detail ]


viewAmount : String -> Html msg
viewAmount amount =
    Html.span [ Attr.class "flex min-h-8 min-w-12 items-center justify-center rounded-badge bg-accent-soft px-2 text-center text-amount text-accent" ]
        [ Html.text amount ]


viewName : String -> String -> Html msg
viewName name detail =
    Html.span [ Attr.class "flex min-w-0 flex-col" ]
        [ Html.span [ Attr.class "font-strong" ] [ Html.text name ]
        , Optional.unless (detail == "") (viewDetail detail)
        ]


viewDetail : String -> Html msg
viewDetail detail =
    Html.span [ Attr.class "text-detail text-ink-soft" ] [ Html.text detail ]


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


labelled : Html.Attribute msg -> List { label : Html msg, content : List (Html msg) } -> Html msg
labelled textSize rows =
    Html.ul [ Attr.class "flex flex-col gap-1", textSize ]
        (List.map
            (\{ label, content } ->
                Html.li [] (Html.strong [] [ label ] :: Html.text " " :: content)
            )
            rows
        )
