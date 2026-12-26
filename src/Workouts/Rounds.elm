module Workouts.Rounds exposing (toRows, view)

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import UI.RowList as RowList exposing (AmountLink)
import Workouts.Prescription as Prescription exposing (Overview(..), Row)


view : (Row -> List (AmountLink msg)) -> Overview -> Html msg
view rowLinks overview =
    let
        viewRows : List Row -> Html msg
        viewRows rows =
            if List.isEmpty rows then
                Html.text "Rest"

            else
                List.concatMap rowLinks rows |> RowList.amountLinks
    in
    case overview of
        EveryRound rows ->
            viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList rounds |> List.indexedMap (\index rows -> viewNumberedRound index (viewRows rows)))


viewNumberedRound : Int -> Html msg -> Html msg
viewNumberedRound index rows =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-label" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , rows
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
