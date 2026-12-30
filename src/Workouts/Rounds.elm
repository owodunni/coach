module Workouts.Rounds exposing (toRows, view)

import Exercises.Exercise exposing (Exercise)
import Exercises.Preference as Preference exposing (Preference, Preferences)
import Exercises.PreferenceView as PreferenceView
import Html exposing (Html)
import Html.Attributes as Attr
import Id exposing (ExerciseId)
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
                Html.p [] (LinkedText.view links "Rest")

            else
                List.concatMap rowLinks rows |> RowList.amountLinks
    in
    case overview of
        EveryRound [] ->
            Html.text ""

        EveryRound rows ->
            viewRows rows

        RoundByRound rounds ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (List.map (\same -> viewSameRounds links same (viewRows same.rows)) rounds)


viewSameRounds : Links Route -> SameRounds -> Html msg -> Html msg
viewSameRounds links { first, last, restSeconds } rows =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-label" ]
            [ LinkedText.viewTitle links
                (Word.definition Glossary.round)
                (if first == last then
                    "Round " ++ String.fromInt first

                 else
                    "Rounds " ++ String.fromInt first ++ "–" ++ String.fromInt last
                )
            ]
        , rows
        , Optional.unless (restSeconds == 0)
            (Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links ("Then rest " ++ Format.clockTime restSeconds)))
        ]


toRows : { toRoute : Exercise -> Route, undo : Maybe (Html msg), preferences : Preferences, onToggle : ExerciseId -> Preference -> msg } -> Row -> List (AmountLink msg)
toRows { toRoute, undo, preferences, onToggle } row =
    let
        toLink : String -> Exercise -> AmountLink msg
        toLink amount exercise =
            { amount = amount
            , name = exercise.name
            , detail = Prescription.rowDetail row
            , href = Route.toHref (toRoute exercise)
            , undo = undo
            , action = PreferenceView.viewInRow { chosen = Preference.chosenFor exercise.id preferences, onToggle = onToggle exercise.id } exercise
            }

        ( first, others ) =
            row.options
    in
    toLink row.amount first :: List.map (toLink "or") others
