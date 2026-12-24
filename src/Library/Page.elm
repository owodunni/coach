module Library.Page exposing (Model, Msg(..), init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Library.Entry as Entry exposing (Entry, Topic(..))
import Route
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction
import Wiki.LinkedText as LinkedText
import Wiki.Word as Word


type alias Model =
    { query : String
    , onlyAbout : Maybe Topic
    }


type Msg
    = QueryTyped String
    | TopicChosen (Maybe Topic)


init : Model
init =
    { query = "", onlyAbout = Nothing }


update : Msg -> Model -> Model
update msg model =
    case msg of
        QueryTyped query ->
            { model | query = query }

        TopicChosen topic ->
            { model | onlyAbout = topic }


view : Contents -> Model -> Html Msg
view contents model =
    Screen.view (LinkedText.viewWord (Contents.links contents) (Word.definition Glossary.library) "Library")
        [ SearchField.view { label = "Search exercises and words", value = model.query, onInput = QueryTyped }
        , Choice.viewUntitled
            { label = "Show"
            , options =
                [ ( "All", Nothing ), ( "Exercises", Just Exercise ), ( "Words", Just Word ) ]
                    |> List.map (\( label, topic ) -> { label = label, chosen = model.onlyAbout == topic, onPress = TopicChosen topic })
            }
        , if String.trim model.query == "" && model.onlyAbout /= Just Exercise then
            viewIntroduction

          else
            Html.text ""
        , case Entry.all contents |> List.filter (isShown model.onlyAbout) |> Entry.search model.query of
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
                topicName topic

            else
                ""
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
