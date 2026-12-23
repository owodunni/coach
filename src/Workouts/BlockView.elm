module Workouts.BlockView exposing (view, viewNamed)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format
import UI.RowList as RowList
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription
import Workouts.Rounds as Rounds


view : Links Route -> Block -> Html msg
view links =
    viewUnder links (Html.text "")


{-| Its name leads to the block, with what goes well with it.
-}
viewNamed : Links Route -> Block -> Html msg
viewNamed links block =
    viewUnder links
        (Html.a [ Attr.href (Route.toHref (Route.Block block.id)), Attr.class "-my-1.5 flex min-h-11 items-center self-start link-action" ]
            [ Html.text block.name ]
        )
        block


viewUnder : Links Route -> Html msg -> Block -> Html msg
viewUnder links name { kind, prescription } =
    Html.section [ Attr.class "flex flex-col gap-2" ]
        [ Html.div [ Attr.class "flex flex-col" ]
            [ Html.div [ Attr.class "flex flex-wrap items-center gap-x-2" ]
                [ Html.h2 [ Attr.class "text-section" ] [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format) ]
                , LinkedText.viewPill links (WordFor.kind kind) (Block.kindName kind)
                ]
            , name
            , Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links (Format.explain prescription.format))
            ]
        , Rounds.view RowList.amountLinks prescription
        , if Prescription.startsOver prescription then
            Html.p [ Attr.class "text-ink-soft" ] [ Html.text "Then start over." ]

          else
            Html.text ""
        ]
