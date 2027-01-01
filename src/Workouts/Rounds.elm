module Workouts.Rounds exposing (toRows, view)

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Preferences.Preference as Preference
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import Route exposing (Route)
import Timer.Format as Format
import UI.Optional as Optional
import UI.RowList as RowList exposing (AmountLink)
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Prescription as Prescription exposing (Overview(..), Row, SameRounds)


view : Links Route -> (Row -> List (AmountLink msg)) -> Overview -> Html msg
view links rowLinks overview =
    let
        viewRows : List Row -> Html msg
        viewRows rows =
            if List.isEmpty rows then
                Html.p [ Attr.class "py-1.5" ] (LinkedText.view links "Rest")

            else
                List.concatMap rowLinks rows |> RowList.amountLinks
    in
    case overview of
        EveryRound [] ->
            Html.text ""

        EveryRound rows ->
            viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col" ]
                (Html.p [ Attr.class "text-detail text-ink-soft" ] [ LinkedText.viewTitle links (Word.definition Glossary.round) "Rounds" ]
                    :: List.map (\same -> viewSameRounds links same (viewRows same.rows)) rounds
                )


{-| The heading above them says "Rounds" once. Only who cannot see that hears it with every number.
-}
viewSameRounds : Links Route -> SameRounds -> Html msg -> Html msg
viewSameRounds links { first, last, restSeconds } rows =
    Html.div [ Attr.class "flex gap-2" ]
        [ Html.h3 [ Attr.class "w-12 shrink-0 py-1.5 text-ink-soft" ]
            (if first == last then
                [ Html.span [ Attr.class "sr-only" ] [ Html.text "Round " ], Html.text (String.fromInt first) ]

             else
                [ Html.span [ Attr.class "sr-only" ] [ Html.text "Rounds " ], Html.text (String.fromInt first ++ "–" ++ String.fromInt last) ]
            )
        , Html.div [ Attr.class "min-w-0 flex-1" ]
            [ rows
            , Optional.unless (restSeconds == 0)
                (Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links ("Then rest " ++ Format.clockTime restSeconds)))
            ]
        ]


toRows : { toRoute : Exercise -> Route, undo : Maybe (Html msg), choosing : Choosing msg } -> Row -> List (AmountLink msg)
toRows { toRoute, undo, choosing } row =
    let
        toLink : String -> Exercise -> AmountLink msg
        toLink amount exercise =
            { amount = amount
            , name = exercise.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (toRoute exercise)
            , undo = undo
            , action = PreferenceView.viewInRow (PreferenceView.forSubject choosing (Preference.forExercise exercise.id) exercise.name)
            }

        ( first, others ) =
            row.options
    in
    toLink row.amount first :: List.map (toLink "or") others
