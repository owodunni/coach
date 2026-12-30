module Workouts.WorkoutView exposing (viewList, viewPreference, viewSummary)

import Html exposing (Html)
import Html.Attributes as Attr
import Id exposing (WorkoutId)
import Library.Own as Own
import Preferences.Preference as Preference
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import Route exposing (Route)
import UI.Optional as Optional
import UI.RowList as RowList
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company(..))
import Workouts.Workout as Workout exposing (Original, Workout)
import Workouts.WorkoutId as WorkoutId


viewList : Choosing msg -> List Workout -> Html msg
viewList choosing =
    List.map
        (\workout ->
            RowList.link { title = workout.name, detail = Own.describeWorkout workout, href = Route.toHref (Route.Workout workout.id) }
                |> RowList.withAction (viewPreference choosing workout)
        )
        >> RowList.view


{-| Nothing for a composed workout.
-}
viewPreference : Choosing msg -> Workout -> Html msg
viewPreference choosing { id, name } =
    Preference.forWorkout id |> Optional.view (\subject -> PreferenceView.viewInRow (PreferenceView.forSubject choosing subject name))


viewSummary : Links Route -> List (Html.Attribute msg) -> Workout -> Html msg
viewSummary links attributes workout =
    Html.div attributes [ Html.p [] (viewTimeAndNeeds links workout), viewOrigin links workout ]


{-| Where a workout comes from that is not from the library.
-}
viewOrigin : Links Route -> Workout -> Html msg
viewOrigin links ({ id, remix } as workout) =
    let
        original : Original
        original =
            Workout.original workout

        viewOriginal : WorkoutId -> Html msg
        viewOriginal originalId =
            Html.a [ Attr.href (Route.toHref (Route.Workout originalId)), Attr.class "py-2.5 link-word" ] [ Html.text original.name ]

        viewLine : List (Html msg) -> Html msg
        viewLine =
            Html.p [ Attr.class "min-h-11 py-2.5" ]
    in
    if Workout.yourRemix workout /= Nothing then
        viewLine [ LinkedText.viewWord links (Word.definition Glossary.remix) "Remix", Html.text " of ", viewOriginal original.id ]

    else if remix /= Nothing || hasReplacedBlocks id then
        viewLine
            [ viewOriginal
                (if hasReplacedBlocks id then
                    WorkoutId.asSaved id

                 else
                    original.id
                )
            , Html.text " without what you "
            , LinkedText.viewWord links (Word.definition Glossary.avoided) "avoid"
            ]

    else
        Optional.when (WorkoutId.isComposed id)
            (viewLine [ LinkedText.viewWord links (Word.definition Glossary.composedWorkout) "Composed workout" ])


hasReplacedBlocks : WorkoutId -> Bool
hasReplacedBlocks =
    WorkoutId.replacedBlocksIn >> List.isEmpty >> not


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
