module Workouts.Rounds exposing (ViewRows, toRows, view, viewWith)

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import UI.RowList exposing (AmountLink)
import Workouts.Prescription as Prescription exposing (Overview(..), Prescription, Row)


type alias ViewRows msg =
    List (AmountLink msg) -> Html msg


view : ViewRows msg -> Prescription -> Html msg
view viewRows =
    Prescription.overview >> viewWith (toRows (.id >> Route.Exercise)) viewRows


viewWith : (Row -> List (AmountLink msg)) -> ViewRows msg -> Overview -> Html msg
viewWith rowLinks viewRows overview =
    case overview of
        EveryRound rows ->
            viewRows (List.concatMap rowLinks rows)

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList rounds |> List.indexedMap (\index rows -> viewNumberedRound index (viewRows (List.concatMap rowLinks rows))))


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
