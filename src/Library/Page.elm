module Library.Page exposing (Model, Msg, init, update, view)

import Exercises.Exercise as Exercises
import Html exposing (Html)
import Html.Attributes as Attr
import Library.Entry as Entry exposing (Entry, Topic(..))
import Route
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction
import Wiki.LinkedText as LinkedText
import Wiki.Word as Word


type alias Model =
    { search : String
    , onlyAbout : Maybe Topic
    }


type Msg
    = SearchTyped String
    | TopicChosen (Maybe Topic)


init : Model
init =
    { search = "", onlyAbout = Nothing }


update : Msg -> Model -> Model
update msg model =
    case msg of
        SearchTyped text ->
            { model | search = text }

        TopicChosen topic ->
            { model | onlyAbout = topic }


view : Contents -> List Exercises.Exercise -> Model -> Html Msg
view contents exercises model =
    Screen.view (LinkedText.viewTitle (Contents.links contents) (Word.definition Glossary.library) "Library")
        [ Html.div [ Attr.class "flex gap-2" ]
            [ SearchField.view { label = "Search exercises and words", value = model.search, onInput = SearchTyped }
            , if model.onlyAbout == Just Word then
                Html.text ""

              else
                Button.secondaryIconLink { label = "New exercise", icon = Icon.plus, href = Route.toHref Route.NewExercise }
            ]
        , Choice.viewUntitled
            { label = "Show"
            , options =
                [ ( "All", Nothing ), ( "Exercises", Just Exercise ), ( "Words", Just Word ) ]
                    |> List.map (\( label, topic ) -> { label = label, chosen = model.onlyAbout == topic, onPress = TopicChosen topic })
            }
        , if String.trim model.search /= "" || model.onlyAbout == Just Exercise then
            Html.text ""

          else
            viewIntroduction
        , case Entry.all exercises contents |> List.filter (isShown model.onlyAbout) |> Entry.search model.search of
            [] ->
                Screen.message [ Html.text (nothingFound model.onlyAbout) ]

            found ->
                found |> List.map (viewEntry model.onlyAbout) |> RowList.view
        ]


isShown : Maybe Topic -> Entry -> Bool
isShown onlyAbout { topic } =
    onlyAbout == Nothing || onlyAbout == Just topic


viewIntroduction : Html msg
viewIntroduction =
    Html.div [ Attr.class "rounded-card bg-accent-soft" ]
        [ RowList.link
            { title = Introduction.title
            , detail = "From a whole workout down to one set"
            , href = Route.toHref Route.Wiki
            }
        ]


viewEntry : Maybe Topic -> Entry -> Html msg
viewEntry onlyAbout { title, summary, topic, route } =
    RowList.shortLink
        { title = title
        , detail = summary
        , tag =
            if onlyAbout == Nothing then
                Just (topicName topic)

            else
                Nothing
        , href = Route.toHref route
        }


topicName : Topic -> String
topicName topic =
    case topic of
        Exercise ->
            "Exercise"

        Word ->
            "Word"


nothingFound : Maybe Topic -> String
nothingFound onlyAbout =
    case onlyAbout of
        Nothing ->
            "No exercise or word matches."

        Just Exercise ->
            "No exercise matches."

        Just Word ->
            "No word matches."
