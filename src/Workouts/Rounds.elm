module Workouts.Rounds exposing (ViewRows, view)

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription, Row)


type alias ViewRows msg =
    List { amount : String, name : String, detail : String, href : String } -> Html msg


view : ViewRows msg -> Prescription -> Html msg
view viewRows prescription =
    case Prescription.overview prescription of
        EveryRound rows ->
            viewRound viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList rounds |> List.indexedMap (viewNumberedRound viewRows))


viewNumberedRound : ViewRows msg -> Int -> List Row -> Html msg
viewNumberedRound viewRows index rows =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-label" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , viewRound viewRows rows
        ]


viewRound : ViewRows msg -> List Row -> Html msg
viewRound viewRows =
    List.concatMap
        (\row ->
            let
                ( first, others ) =
                    row.options
            in
            { amount = row.amount
            , name = first.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (Route.Exercise first.id)
            }
                :: List.map (\option -> { amount = "or", name = option.name, detail = Prescription.rowDetail row, href = Route.toHref (Route.Exercise option.id) }) others
        )
        >> viewRows
