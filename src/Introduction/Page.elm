module Introduction.Page exposing (Parts, view)

import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import Introduction.Step as Step exposing (Step)
import Preferences.Preference as Preference exposing (Preference(..))
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import UI.Button as Button
import UI.Icon as Icon
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Links as Links
import Workouts.Filter as Filter exposing (Filter)
import Workouts.FilterSheet as FilterSheet
import Workouts.Set as Set


type alias Parts msg =
    { filterSheet : FilterSheet.Model
    , onFilter : FilterSheet.Msg -> msg
    , equipment : List Equipment
    , exercises : List Exercise
    , choosing : Choosing msg
    , onDone : Step -> msg
    }


type alias Content msg =
    { title : String, button : String, content : List (Html msg) }


{-| Its words are no links, as one would lead away from the questions.
-}
view : Parts msg -> Step -> Html msg
view parts step =
    let
        { title, button, content } =
            contentOf parts step
    in
    Screen.viewStep
        { progress = Step.questionNumber step |> Maybe.map (\number -> { number = number, of_ = List.length Step.questions })
        , title = title
        , action =
            Html.div [ Attr.class "grid ignores-double-tap" ]
                [ Button.primary
                    { label = button, onPress = parts.onDone step }
                ]
        }
        content


contentOf : Parts msg -> Step -> Content msg
contentOf { filterSheet, onFilter, equipment, exercises, choosing } step =
    let
        filter : Filter
        filter =
            Filter.evenWhenOff filterSheet.setting
    in
    case step of
        Step.Welcome ->
            { title = "Welcome to Coach"
            , button = "Get started"
            , content =
                [ Html.div [ Attr.class "self-center py-4" ] [ Icon.logo ]
                , Html.ul [ Attr.class "flex flex-col gap-4" ]
                    [ viewPoint Icon.dumbbell "CrossFit workouts at home"
                    , viewPoint Icon.calendar "One every day, no planning"
                    , viewPoint Icon.starred "Fits your time, equipment and taste"
                    ]
                ]
            }

        Step.Time ->
            { title = "How much time do you have?"
            , button = nextUnlessNone "Skip" filter.times
            , content =
                [ FilterSheet.viewTimes Links.none filter.times |> Html.map onFilter
                ]
            }

        Step.Equipment ->
            { title = "What equipment do you have?"
            , button = nextUnlessNone "No equipment" filter.equipment
            , content = [ FilterSheet.viewEquipment Links.none equipment filterSheet |> Html.map onFilter ]
            }

        Step.Exercises ->
            { title = "Which exercises do you love or avoid?"
            , button = "Show today’s workout"
            , content =
                [ Html.div [ Attr.class "flex flex-col gap-1" ]
                    [ PreferenceView.viewAbout Favourite (Html.p [] [ Html.text "You get it more often." ])
                    , PreferenceView.viewAbout Avoided (Html.p [] [ Html.text "You never get it." ])
                    ]
                , exercises
                    |> List.filter (Set.hasEquipmentFor filter.equipment)
                    |> List.map (viewExercise choosing)
                    |> RowList.view
                ]
            }


viewPoint : Html msg -> String -> Html msg
viewPoint icon text =
    Html.li [ Attr.class "flex items-center gap-4 text-lead" ]
        [ Html.span [ Attr.class "flex size-control shrink-0 items-center justify-center material-card rounded-card text-accent" ] [ icon ]
        , Html.text text
        ]


nextUnlessNone : String -> List answer -> String
nextUnlessNone none answers =
    if List.isEmpty answers then
        none

    else
        "Next"


viewExercise : Choosing msg -> Exercise -> Html msg
viewExercise choosing { id, name } =
    RowList.plain { title = name, detail = "" }
        |> RowList.withAction (Html.div [ Attr.class "flex" ] (PreferenceView.viewInCorner choosing (Preference.forExercise id) name))
