module Workouts.WorkoutView exposing (viewList, viewSummary)

import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Route exposing (Route)
import UI.Optional as Optional
import UI.RowList as RowList
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company(..))
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutId as WorkoutId


viewList : List Workout -> Html msg
viewList =
    List.map (\workout -> { title = workout.name, detail = Own.describeWorkout workout, href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links


viewSummary : Links Route -> List (Html.Attribute msg) -> Workout -> Html msg
viewSummary links attributes workout =
    Html.div attributes [ Html.p [] (viewTimeAndNeeds links workout), viewOrigin links workout ]


{-| Where a workout comes from that is not from the library.
-}
viewOrigin : Links Route -> Workout -> Html msg
viewOrigin links ({ id, remix } as workout) =
    case remix of
        Just { original } ->
            let
                viewOriginal : Html msg
                viewOriginal =
                    Html.a [ Attr.href (Route.toHref (Route.Workout original.id)), Attr.class "py-2.5 link-word" ] [ Html.text original.name ]
            in
            Html.p [ Attr.class "min-h-11 py-2.5" ]
                (if Workout.yourRemix workout == Nothing then
                    [ viewOriginal, Html.text " without what you ", LinkedText.viewWord links (Word.definition Glossary.avoidedExercise) "avoid" ]

                 else
                    [ LinkedText.viewWord links (Word.definition Glossary.remix) "Remix", Html.text " of ", viewOriginal ]
                )

        Nothing ->
            Optional.when (WorkoutId.isComposed id)
                (Html.p [ Attr.class "min-h-11 py-2.5" ] [ LinkedText.viewWord links (Word.definition Glossary.composedWorkout) "Composed workout" ])


viewTimeAndNeeds : Links Route -> Workout -> List (Html msg)
viewTimeAndNeeds links workout =
    let
        equipment : List (Html msg)
        equipment =
            case Block.equipmentNames (Workout.prescriptions workout) of
                [] ->
                    []

                needed ->
                    [ needed |> String.join ", " |> LinkedText.viewWord links (Word.definition Glossary.equipment) ]

        company : List (Html msg)
        company =
            case Workout.company workout of
                Solo ->
                    []

                WithPartner ->
                    [ LinkedText.viewWord links (Word.definition Glossary.company) (Block.companyName WithPartner) ]
    in
    Html.text (Workout.timeNeeded workout) :: equipment ++ company |> List.intersperse (Html.text " · ")
