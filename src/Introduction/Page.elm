module Introduction.Page exposing (Parts, view)

import Exercises.Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id exposing (EquipmentId)
import Introduction.Library
import Introduction.Step as Step exposing (Step)
import Library.Entry as Entry exposing (Entry, Topic(..))
import Library.EntryList as EntryList
import List.Extra as List
import Preferences.Preference exposing (Choosable, Preference(..), Preferences, WhenTakenBack(..))
import Preferences.PreferenceView as PreferenceView exposing (Choosing)
import Route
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
    , entries : List Entry
    , preferences : Preferences
    , exerciseList : EntryList.Model
    , onExerciseList : EntryList.Msg -> msg
    , onTogglePreference : WhenTakenBack -> Choosable -> Preference -> msg
    , onDone : Step -> msg
    }


type alias Content msg =
    { title : String, isWithinReach : Bool, button : String, content : List (Html msg) }


{-| Its words are no links, as one would lead away from the questions.
-}
view : Parts msg -> Step -> Html msg
view parts step =
    let
        { title, isWithinReach, button, content } =
            contentOf parts step
    in
    Screen.viewStep
        { progress = Step.questionNumber step |> Maybe.map (\number -> { number = number, of_ = List.length Step.questions })
        , title = title
        , isWithinReach = isWithinReach
        , action =
            Html.div [ Attr.class "grid ignores-double-tap" ]
                [ Button.primary
                    { label = button, onPress = parts.onDone step }
                ]
        }
        content


contentOf : Parts msg -> Step -> Content msg
contentOf ({ filterSheet, onFilter, equipment } as parts) step =
    let
        filter : Filter
        filter =
            Filter.evenWhenOff filterSheet.setting
    in
    case step of
        Step.Welcome ->
            { title = "Welcome to Coach"
            , isWithinReach = False
            , button = "Get started"
            , content =
                [ Html.div [ Attr.class "self-center py-4" ] [ Icon.logo ]
                , Html.ul [ Attr.class "flex flex-col gap-4" ]
                    [ viewPoint Icon.dumbbell "CrossFit workouts at home"
                    , viewPoint Icon.calendar "A new workout every day"
                    , viewPoint Icon.starred "Fits your time, equipment and taste"
                    ]
                ]
            }

        Step.Time ->
            { title = "How much time do you have?"
            , isWithinReach = True
            , button = nextUnlessNone "Skip" filter.times
            , content =
                [ FilterSheet.viewTimes Links.none filter.times |> Html.map onFilter
                ]
            }

        Step.Equipment ->
            { title = "What equipment do you have?"
            , isWithinReach = False
            , button = nextUnlessNone "No equipment" filter.equipment
            , content = [ FilterSheet.viewEquipment Links.none equipment filterSheet |> Html.map onFilter ]
            }

        Step.Exercises ->
            { title = "Which exercises do you love or avoid?"
            , isWithinReach = False
            , button = "Show today’s workout"
            , content =
                [ Html.div [ Attr.class "flex flex-col gap-1" ]
                    [ PreferenceView.viewAbout Favourite (Html.p [] [ Html.text "You get it more often." ])
                    , PreferenceView.viewAbout Avoided (Html.p [] [ Html.text "You never get it." ])
                    ]
                , Screen.viewStepSearch (EntryList.viewSearchField parts.exerciseList) |> Html.map parts.onExerciseList
                , EntryList.viewChips { hasWords = False } parts.exerciseList |> Html.map parts.onExerciseList
                , Html.Lazy.lazy6 viewExercises parts.onExerciseList parts.onTogglePreference filter.equipment parts.entries parts.preferences parts.exerciseList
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


{-| Lazy, as Main draws the screen again when you have scrolled.
-}
viewExercises :
    (EntryList.Msg -> msg)
    -> (WhenTakenBack -> Choosable -> Preference -> msg)
    -> List EquipmentId
    -> List Entry
    -> Preferences
    -> EntryList.Model
    -> Html msg
viewExercises onList onToggle equipment entries preferences list =
    let
        possible : List Entry
        possible =
            EntryList.found entries preferences list |> List.filter (hasEquipmentFor equipment)
    in
    if List.isEmpty possible then
        Screen.message [ Html.text (EntryList.explainNothingFound { canAvoidHere = True } preferences list) ]

    else
        let
            choosing : Choosing msg
            choosing =
                { preferences = preferences
                , onToggle =
                    \choosable preference ->
                        onToggle
                            (if EntryList.chosenAmong list == Just preference then
                                Leaves

                             else
                                Stays
                            )
                            choosable
                            preference
                }
        in
        possible
            |> viewBelowPopular list
                (EntryList.viewRows { onNearEnd = onList EntryList.EndNeared, viewEntry = viewEntry choosing } list)


{-| Only above the whole list: a search or a chip already shows few.
-}
viewBelowPopular : EntryList.Model -> (List Entry -> Html msg) -> List Entry -> Html msg
viewBelowPopular list viewRows entries =
    if EntryList.isWhole list then
        let
            popular : List Entry
            popular =
                Introduction.Library.popular |> List.filterMap (\{ id } -> List.find (.route >> (==) (Route.Exercise id)) entries)
        in
        Html.div [ Attr.class "flex flex-col gap-4" ]
            [ Screen.sectionUnlessEmpty (Html.text "Popular") viewRows popular
            , entries
                |> List.filter (\entry -> not (List.member entry popular))
                |> Screen.sectionUnlessEmpty (Html.text "Other exercises") viewRows
            ]

    else
        viewRows entries


hasEquipmentFor : List EquipmentId -> Entry -> Bool
hasEquipmentFor equipment { topic } =
    case topic of
        Exercise exercise ->
            Set.hasEquipmentFor equipment exercise

        Word ->
            False


viewEntry : Choosing msg -> Entry -> Html msg
viewEntry choosing entry =
    RowList.shortPlain { title = entry.title, detail = entry.summary }
        |> RowList.withAction
            (Html.div [ Attr.class "flex" ]
                (Entry.subject entry
                    |> Maybe.map (\subject -> PreferenceView.viewInCorner choosing subject entry.title)
                    |> Maybe.withDefault []
                )
            )
