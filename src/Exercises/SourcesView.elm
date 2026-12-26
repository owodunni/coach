module Exercises.SourcesView exposing (view)

import Exercises.Source as Source exposing (Source)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word


view : Links Route -> List Source -> Html msg
view links =
    Screen.sectionUnlessEmpty (LinkedText.viewTitle links (Word.definition Glossary.source) "Sources")
        (List.map viewSource >> RowList.view)


viewSource : Source -> Html msg
viewSource { title, address } =
    Html.div [ Attr.class "px-4 py-1.5" ] [ Link.external { label = title, href = Source.href address } ]
