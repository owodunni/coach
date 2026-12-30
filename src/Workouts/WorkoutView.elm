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
import Workouts.Set as Set exposing (Possible)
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


viewPreference : Choosing msg -> Workout -> Html msg
viewPreference choosing { id, name } =
    PreferenceView.viewInRow (PreferenceView.forSubject choosing (Preference.forWorkout id) name)


viewSummary : Links Route -> List (Html.Attribute msg) -> Possible -> Workout -> Html msg
viewSummary links attributes possible workout =
    Html.div attributes [ Html.p [] (viewTimeAndNeeds links workout), viewOrigin links possible workout ]


{-| Where a workout comes from that is not from the library.
-}
viewOrigin : Links Route -> Possible -> Workout -> Html msg
viewOrigin links possible ({ id, remix } as workout) =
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

    else if WorkoutId.isComposed id then
        viewLine [ LinkedText.viewWord links (Word.definition Glossary.composedWorkout) "Composed workout" ]

    else
        Optional.when (remix /= Nothing || hasReplacedBlocks id)
            (viewLine
                (viewOriginal
                    (if hasReplacedBlocks id then
                        WorkoutId.asSaved id

                     else
                        original.id
                    )
                    :: Html.text " "
                    :: viewWhyReplaced links possible workout
                )
            )


{-| When you opened it from an earlier day, neither may be so any more.
-}
viewWhyReplaced : Links Route -> Possible -> Workout -> List (Html msg)
viewWhyReplaced links { equipment, avoided } workout =
    let
        ( avoidedNow, others ) =
            Workout.changes workout |> List.map (Tuple.second >> Tuple.first) |> List.partition (\{ id } -> List.member id avoided)

        withoutAvoided : List (Html msg)
        withoutAvoided =
            [ Html.text "without what you ", LinkedText.viewWord links (Word.definition Glossary.avoided) "avoid" ]

        withYourEquipment : List (Html msg)
        withYourEquipment =
            [ Html.text "with the ", LinkedText.viewWord links (Word.definition Glossary.equipment) "equipment", Html.text " you have" ]

        reasons : List (List (Html msg))
        reasons =
            [ ( withoutAvoided, not (List.isEmpty avoidedNow) || hasReplacedBlocks workout.id )
            , ( withYourEquipment, List.any (Set.hasEquipmentFor equipment >> not) others )
            ]
                |> List.filter Tuple.second
                |> List.map Tuple.first
    in
    if List.isEmpty reasons then
        [ Html.text "with a ", LinkedText.viewWord links (Word.definition Glossary.substitute) "substitute" ]

    else
        List.intersperse [ Html.text " and " ] reasons |> List.concat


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
