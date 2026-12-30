module Exercises.Page exposing (InWorkout, view)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.Preference as Preference exposing (Preference(..))
import Exercises.SourcesView as SourcesView
import Exercises.VideoView as VideoView
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Attributes as Attr
import List.Extra as List
import Route exposing (Route)
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import Url.Builder
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Change(..), Choices)
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


type alias InWorkout msg =
    { place : String
    , choices : List (Choices msg)
    , toRoute : Exercise -> Route
    }


view : Links Route -> { chosen : Maybe Preference, onToggle : Preference -> msg } -> Maybe (InWorkout msg) -> { shown | exercises : List Exercise, workouts : List Workout } -> Exercise -> Html msg
view links preference inWorkout { exercises, workouts } exercise =
    let
        choices : Maybe (Choices msg)
        choices =
            inWorkout |> Maybe.andThen (.choices >> List.find (.exercise >> .id >> (==) exercise.id))

        allChanges : List Change
        allChanges =
            List.map Attempt.scaling exercise.scalings
                ++ List.map (\( timesAsMuch, substitute ) -> SubstituteWith timesAsMuch substitute) (Exercise.substitutes exercises exercise)

        ( scalings, substitutes ) =
            choices
                |> Maybe.map .offered
                |> Maybe.withDefault allChanges
                |> List.partition (Attempt.substituteIn >> (==) Nothing)

        viewChanges : List Change -> Html msg
        viewChanges =
            List.map (viewChange toRoute choices) >> RowList.view

        toRoute : Exercise -> Route
        toRoute =
            inWorkout |> Maybe.map .toRoute |> Maybe.withDefault (.id >> Route.Exercise)
    in
    Screen.view (Screen.titleBesideAction exercise.name)
        [ inWorkout |> Optional.view (viewInWorkout exercise)
        , Html.p [] [ Html.text exercise.summary ]
        , viewPreference links preference
        , VideoView.view exercise
        , RowList.numbered (List.map Html.text exercise.steps)
        , RowList.view (viewEquipment links exercise :: videoSearchUnlessVideo exercise)
        , ZonesView.view links [ exercise ]
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.skill) "Skills to practise first") viewLinks (Exercise.skills exercise)
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.scaling) "Make it easier") viewChanges scalings
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.substitute) "Do this instead") viewChanges substitutes
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts with it") WorkoutView.viewList (List.filter (Workout.uses exercise) workouts)
        , SourcesView.view links exercise.sources
        ]


viewPreference : Links Route -> { chosen : Maybe Preference, onToggle : Preference -> msg } -> Html msg
viewPreference links { chosen, onToggle } =
    Choice.viewExplained
        { title = LinkedText.viewTitleOf links (Word.definition Glossary.workoutOfTheDay)
        , meaning =
            case chosen of
                Just Favourite ->
                    "More often"

                Just Avoided ->
                    "Never"

                Nothing ->
                    "As usual"
        , options =
            Preference.all
                |> List.map (\preference -> { label = preferenceName preference, chosen = chosen == Just preference, onPress = onToggle preference })
        }


preferenceName : Preference -> String
preferenceName preference =
    case preference of
        Favourite ->
            "Favourite"

        Avoided ->
            "Avoid"


viewEquipment : Links Route -> Exercise -> Html msg
viewEquipment links { equipment } =
    RowList.fact
        { name = LinkedText.viewTitleOf links (Word.definition Glossary.equipment)
        , value =
            Html.text
                (case equipment of
                    [] ->
                        "None"

                    needed ->
                        needed |> List.map .name |> String.join ", "
                )
        }


videoSearchUnlessVideo : Exercise -> List (Html msg)
videoSearchUnlessVideo exercise =
    case exercise.video of
        Just _ ->
            []

        Nothing ->
            [ Html.div [ Attr.class "px-4" ]
                [ Link.external { label = "Find videos on YouTube", href = videoSearch exercise } ]
            ]


viewInWorkout : Exercise -> InWorkout msg -> Html msg
viewInWorkout exercise { place, choices, toRoute } =
    Html.div [ Attr.class "-mt-3 flex flex-col gap-3" ]
        [ Html.p [ Attr.class "text-center text-detail text-ink-soft" ] [ Html.text ("In " ++ place) ]
        , case List.concatMap (\found -> found.offered |> List.filter (Attempt.substituteIn >> (==) (Just exercise)) |> List.map (viewInsteadOf toRoute found)) choices of
            [] ->
                Html.text ""

            rows ->
                RowList.view rows
        ]


viewInsteadOf : (Exercise -> Route) -> Choices msg -> Change -> Html msg
viewInsteadOf toRoute found change =
    viewChoice toRoute found { title = "Instead of " ++ found.exercise.name, detail = Attempt.changeName change, about = Just found.exercise } change


viewLinks : List Exercise -> Html msg
viewLinks =
    List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
        >> RowList.links


viewChange : (Exercise -> Route) -> Maybe (Choices msg) -> Change -> Html msg
viewChange toRoute choices change =
    let
        name : String
        name =
            Attempt.changeName change
    in
    case ( choices, Attempt.substituteIn change ) of
        ( Just found, substitute ) ->
            viewChoice toRoute found { title = name, detail = substitute |> Maybe.map .summary |> Maybe.withDefault "", about = substitute } change

        ( Nothing, Just exercise ) ->
            RowList.link { title = name, detail = exercise.summary, href = Route.toHref (toRoute exercise) }

        ( Nothing, Nothing ) ->
            Html.p [ Attr.class "px-4 py-3" ] [ Html.text name ]


viewChoice : (Exercise -> Route) -> Choices msg -> { title : String, detail : String, about : Maybe Exercise } -> Change -> Html msg
viewChoice toRoute { chosen, choose } { title, detail, about } change =
    let
        ( action, choice ) =
            if chosen == Just change then
                ( "Undo", Nothing )

            else
                ( "Choose", Just change )

        row : Html msg
        row =
            RowList.button { title = title, detail = detail, action = action, for = Attempt.changeName change, onPress = choose choice }
    in
    case about of
        Just exercise ->
            row |> RowList.withAction (Link.icon { label = "About " ++ exercise.name, icon = Icon.book, href = Route.toHref (toRoute exercise) })

        Nothing ->
            row


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
