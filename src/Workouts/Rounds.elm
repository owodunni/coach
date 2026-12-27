module Workouts.Rounds exposing (toRows, view)

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format
import UI.RowList as RowList exposing (AmountLink)
import Workouts.Prescription as Prescription exposing (Overview(..), Row, SameRounds)


{-| Without any rows, a video shows what to do.
-}
view : (Row -> List (AmountLink msg)) -> Overview -> Html msg
view rowLinks overview =
    let
        viewRows : List Row -> Html msg
        viewRows rows =
            List.concatMap rowLinks rows |> RowList.amountLinks
    in
    case overview of
        EveryRound [] ->
            Html.text ""

        EveryRound rows ->
            viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-3" ]
                (List.map
                    (\same ->
                        viewSameRounds same
                            (if List.isEmpty same.rows then
                                Html.text "Rest"

                             else
                                viewRows same.rows
                            )
                    )
                    rounds
                )


viewSameRounds : SameRounds -> Html msg -> Html msg
viewSameRounds { first, last, restSeconds } rows =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-label" ]
            [ Html.text
                (if first == last then
                    "Round " ++ String.fromInt first

                 else
                    "Rounds " ++ String.fromInt first ++ "–" ++ String.fromInt last
                )
            ]
        , rows
        , if restSeconds == 0 then
            Html.text ""

          else
            Html.p [ Attr.class "text-ink-soft" ] [ Html.text ("Then rest " ++ Format.clockTime restSeconds) ]
        ]


toRows : (Exercise -> Route) -> Row -> List (AmountLink msg)
toRows toRoute row =
    let
        toLink : String -> Exercise -> AmountLink msg
        toLink amount exercise =
            { amount = amount
            , name = exercise.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (toRoute exercise)
            , action = Nothing
            }

        ( first, others ) =
            row.options
    in
    toLink row.amount first :: List.map (toLink "or") others
