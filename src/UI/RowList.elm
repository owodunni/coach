module UI.RowList exposing (amounts, links, optionalLinks)

import Html exposing (Html)
import Html.Attributes as Attr


links : List { title : String, detail : String, href : String } -> Html msg
links =
    List.map (\{ title, detail, href } -> { title = title, detail = detail, href = Just href })
        >> optionalLinks


optionalLinks : List { title : String, detail : String, href : Maybe String } -> Html msg
optionalLinks rows =
    Html.ul [ Attr.class "flex flex-col gap-3" ]
        (List.map
            (\{ title, detail, href } ->
                Html.li []
                    [ case href of
                        Just address ->
                            Html.a [ Attr.href address, Attr.class "flex min-h-11 flex-col gap-1 rounded-lg border border-line bg-card p-4" ]
                                (viewTexts title detail)

                        Nothing ->
                            Html.div [ Attr.class "flex flex-col gap-1 px-4 py-1" ] (viewTexts title detail)
                    ]
            )
            rows
        )


viewTexts : String -> String -> List (Html msg)
viewTexts title detail =
    [ Html.span [ Attr.class "font-semibold" ] [ Html.text title ]
    , if detail == "" then
        Html.text ""

      else
        Html.span [ Attr.class "text-sm text-ink-soft" ] [ Html.text detail ]
    ]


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
