module Workouts.BlockView exposing (Heading, view, viewExplanation, viewInWorkout)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format
import UI.Icon as Icon
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription


{-| Html.h2 or Html.h3, for the place of the blocks on the screen.
-}
type alias Heading msg =
    List (Html.Attribute msg) -> List (Html msg) -> Html msg


{-| On a screen that already has its name and its time.
-}
view : Links Route -> Html msg -> Block -> Html msg
view links rounds block =
    viewUnder links [] [ viewExplanation links block ] rounds block


{-| A block that is all of the workout often has the same name, which is then left out.
-}
viewInWorkout : Links Route -> { heading : Heading msg, isWholeWorkout : Bool, explanation : List (Html msg) } -> Html msg -> Block -> Html msg
viewInWorkout links { heading, isWholeWorkout, explanation } rounds block =
    viewUnder links
        (if isWholeWorkout then
            []

         else
            [ viewNameAndTime heading block ]
        )
        explanation
        rounds
        block


viewExplanation : Links Route -> Block -> Html msg
viewExplanation links { prescription } =
    Html.p [ Attr.class "mt-2 text-detail text-ink-soft" ] (LinkedText.view links (Format.explain prescription.format))


{-| The name leads to the block, with what goes well with it.
-}
viewNameAndTime : Heading msg -> Block -> Html msg
viewNameAndTime heading { id, name, prescription } =
    Html.div [ Attr.class "-my-2 flex items-center justify-between gap-2" ]
        [ heading [ Attr.class "min-w-0 text-subsection" ]
            [ Html.a [ Attr.href (Route.toHref (Route.Block id)), Attr.class "flex min-h-11 items-center" ]
                [ Html.text name, Html.span [ Attr.class "text-ink-soft" ] [ Icon.forward ] ]
            ]
        , Html.span [ Attr.class "shrink-0 font-strong" ] [ Html.text (Format.timeNeeded (Format.totalSeconds prescription.format)) ]
        ]


viewUnder : Links Route -> List (Html msg) -> List (Html msg) -> Html msg -> Block -> Html msg
viewUnder links nameAndTime explanation rounds { kind, prescription } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.div [ Attr.class "flex flex-col" ]
            (nameAndTime
                ++ Html.p [ Attr.class "text-ink-soft" ]
                    [ LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind)
                    , Html.text " · "
                    , LinkedText.viewWord links (WordFor.format prescription.format) (Format.describeRounds prescription.format)
                    ]
                :: explanation
            )
        , rounds
        , if Prescription.startsOver prescription then
            Html.p [ Attr.class "text-detail text-ink-soft" ] [ Html.text "Then start over." ]

          else
            Html.text ""
        ]
