module Exercises.Page exposing (InWorkout, view)

import Exercises.Exercise as Exercise exposing (Exercise)
import Exercises.SourcesView as SourcesView
import Exercises.VideoView as VideoView
import Exercises.Zones as Zones exposing (Zone)
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Own as Own
import Route exposing (Route)
import UI.Button as Button
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Url.Builder
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt exposing (Change(..), Choices)
import Workouts.Workout as Workout exposing (Workout)


type alias InWorkout msg =
    { place : String
    , choices : List (Choices msg)
    , toRoute : Exercise -> Route
    }


view : Links Route -> Maybe (InWorkout msg) -> { shown | exercises : List Exercise, workouts : List Workout } -> Exercise -> Html msg
view links inWorkout { exercises, workouts } exercise =
    let
        choices : Maybe (Choices msg)
        choices =
            inWorkout |> Maybe.andThen (.choices >> List.filter (.exercise >> .id >> (==) exercise.id) >> List.head)

        ( scalings, substitutes ) =
            choices
                |> Maybe.map .offered
                |> Maybe.withDefault (List.map Scale exercise.scalings ++ List.map (\( timesAsMuch, substitute ) -> SubstituteWith timesAsMuch substitute) (Exercise.substitutes exercises exercise))
                |> List.partition (substituteIn >> (==) Nothing)

        viewChanges : List Change -> Html msg
        viewChanges =
            List.map (\change -> viewChange toRoute change |> withChoice choices change) >> RowList.view

        toRoute : Exercise -> Route
        toRoute =
            inWorkout |> Maybe.map .toRoute |> Maybe.withDefault (.id >> Route.Exercise)
    in
    Screen.view (Screen.titleBesideAction exercise.name)
        [ inWorkout |> Maybe.map (viewInWorkout exercise) |> Maybe.withDefault (Html.text "")
        , Html.p [] [ Html.text exercise.summary ]
        , VideoView.view exercise
        , RowList.numbered (List.map Html.text exercise.steps)
        , RowList.view (viewEquipment links exercise :: viewZones links exercise ++ videoSearchUnlessVideo exercise)
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.skill) "Skills to practise first") viewLinks (Exercise.skills exercise)
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.scaling) "Make it easier") viewChanges scalings
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.substitute) "Do this instead") viewChanges substitutes
        , Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.workout) "Workouts with it") viewWorkouts (List.filter (Workout.uses exercise) workouts)
        , SourcesView.view links exercise.sources
        ]


viewEquipment : Links Route -> Exercise -> Html msg
viewEquipment links { equipment } =
    RowList.fact
        { name = LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment"
        , value =
            Html.text
                (case equipment of
                    [] ->
                        "None"

                    needed ->
                        needed |> List.map .name |> String.join ", "
                )
        }


viewZones : Links Route -> Exercise -> List (Html msg)
viewZones links { zones } =
    let
        viewUnlessEmpty : String -> List Zone -> Maybe (Html msg)
        viewUnlessEmpty title shown =
            case shown of
                [] ->
                    Nothing

                _ ->
                    Just
                        (RowList.fact
                            { name = LinkedText.viewTitle links (Word.definition Glossary.zone) title
                            , value = Html.text (shown |> List.map Zones.name |> String.join ", ")
                            }
                        )
    in
    [ zones |> Maybe.map Zones.mainZones |> Maybe.withDefault [] |> viewUnlessEmpty "Main zones"
    , zones |> Maybe.map Zones.lesserZones |> Maybe.withDefault [] |> viewUnlessEmpty "Lesser zones"
    ]
        |> List.filterMap identity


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
        , case List.concatMap (\found -> found.offered |> List.filter (substituteIn >> (==) (Just exercise)) |> List.map (viewInsteadOf toRoute found)) choices of
            [] ->
                Html.text ""

            rows ->
                RowList.view rows
        ]


viewInsteadOf : (Exercise -> Route) -> Choices msg -> Change -> Html msg
viewInsteadOf toRoute found change =
    RowList.link { title = "Instead of " ++ found.exercise.name, detail = Attempt.changeName change, href = Route.toHref (toRoute found.exercise) }
        |> withChoice (Just found) change


viewLinks : List Exercise -> Html msg
viewLinks =
    List.map (\exercise -> { title = exercise.name, detail = exercise.summary, href = Route.toHref (Route.Exercise exercise.id) })
        >> RowList.links


substituteIn : Change -> Maybe Exercise
substituteIn change =
    case change of
        Scale _ ->
            Nothing

        ScaleTo _ ->
            Nothing

        SubstituteWith _ exercise ->
            Just exercise


viewChange : (Exercise -> Route) -> Change -> Html msg
viewChange toRoute change =
    let
        viewScaling : Html msg
        viewScaling =
            Html.p [ Attr.class "px-4 py-3" ] [ Html.text (Attempt.changeName change) ]
    in
    case change of
        Scale _ ->
            viewScaling

        ScaleTo _ ->
            viewScaling

        SubstituteWith _ exercise ->
            RowList.link { title = Attempt.changeName change, detail = exercise.summary, href = Route.toHref (toRoute exercise) }


withChoice : Maybe (Choices msg) -> Change -> Html msg -> Html msg
withChoice choices change row =
    case choices of
        Nothing ->
            row

        Just { chosen, choose } ->
            let
                ( label, choice ) =
                    if chosen == Just change then
                        ( "Undo", Nothing )

                    else
                        ( "Choose", Just change )
            in
            row |> RowList.withButton (Button.quietFor { label = label, for = Attempt.changeName change, onPress = choose choice })


viewWorkouts : List Workout -> Html msg
viewWorkouts =
    List.map (\workout -> { title = workout.name, detail = Own.sayWhenOwn workout (Workout.describeWithNeeds workout), href = Route.toHref (Route.Workout workout.id) })
        >> RowList.links


videoSearch : Exercise -> String
videoSearch exercise =
    Url.Builder.crossOrigin "https://www.youtube.com"
        [ "results" ]
        [ Url.Builder.string "search_query" ("CrossFit how to " ++ exercise.name) ]
