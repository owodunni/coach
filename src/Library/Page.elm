module Library.Page exposing (Model, Msg, init, update, view)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Library.Entry as Entry exposing (Entry, Topic(..))
import Route exposing (Route)
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import UI.SearchField as SearchField
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


type alias Model =
    { search : String
    , onlyAbout : Maybe Topic
    , rowsDrawn : Int
    }


type Msg
    = SearchTyped String
    | TopicChosen (Maybe Topic)
    | EndNeared


init : Model
init =
    { search = "", onlyAbout = Nothing, rowsDrawn = RowList.rowsAtOnce }


update : Msg -> Model -> Model
update msg model =
    case msg of
        SearchTyped text ->
            { model | search = text, rowsDrawn = RowList.rowsAtOnce }

        TopicChosen topic ->
            { model | onlyAbout = topic, rowsDrawn = RowList.rowsAtOnce }

        EndNeared ->
            { model | rowsDrawn = model.rowsDrawn + RowList.rowsAtOnce }


view : Links Route -> List Entry -> Model -> Html Msg
view links entries model =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.library) "Library")
        [ SearchField.view { label = "Search exercises and words", value = model.search, onInput = SearchTyped }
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
        , Html.Lazy.lazy2 viewFound entries model
        ]


{-| Lazy, as it goes through all the entries, and Main draws the screen again when you have scrolled.
-}
viewFound : List Entry -> Model -> Html Msg
viewFound entries { search, onlyAbout, rowsDrawn } =
    case List.filter (isShown onlyAbout) entries |> Entry.search search of
        [] ->
            Screen.message [ Html.text (nothingFound onlyAbout) ]

        found ->
            RowList.long
                { drawn = rowsDrawn
                , onNearEnd = EndNeared
                , toKey = .route >> Route.toHref
                , viewItem =
                    if onlyAbout == Nothing then
                        viewWithTopic

                    else
                        viewWithoutTopic
                }
                found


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


viewWithTopic : Entry -> Html msg
viewWithTopic entry =
    viewEntry (Just (topicName entry.topic)) entry


viewWithoutTopic : Entry -> Html msg
viewWithoutTopic =
    viewEntry Nothing


viewEntry : Maybe String -> Entry -> Html msg
viewEntry tag { title, summary, route } =
    RowList.shortLink { title = title, detail = summary, tag = tag, href = Route.toHref route }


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
