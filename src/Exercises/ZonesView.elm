module Exercises.ZonesView exposing (view, viewMuscle, viewZone)

import Exercises.Body as Body
import Exercises.Exercise exposing (Exercise)
import Exercises.Muscle exposing (Muscle)
import Exercises.Zones as Zones exposing (Working, Zone, Zones)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.RowList as RowList
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word exposing (Definition)
import Wiki.WordFor as WordFor


view : Links Route -> List Exercise -> Html msg
view links exercises =
    let
        each : List Zones
        each =
            List.filterMap .zones exercises

        muscles : Working Muscle
        muscles =
            Zones.muscles each
    in
    if List.isEmpty (muscles.main ++ muscles.lesser) then
        Html.text ""

    else
        let
            named : Zones
            named =
                Zones.together each
        in
        viewBody links (wordShownFor named) muscles (viewNames links named)


{-| The drawing leads to the words below it, so to a zone when that is all we know.
-}
wordShownFor : Zones -> Muscle -> Definition
wordShownFor zones =
    case Zones.knownMuscles zones of
        Just _ ->
            WordFor.muscle

        Nothing ->
            Zones.zoneOf >> WordFor.zone


viewZone : Links Route -> Zone -> Html msg
viewZone links zone =
    let
        muscles : List Muscle
        muscles =
            Zones.musclesOf zone
    in
    viewBody links
        WordFor.muscle
        { main = muscles, lesser = [] }
        [ viewWords links { title = LinkedText.viewTitle links (Word.definition Glossary.muscle) "Muscles", words = List.map WordFor.muscle muscles } ]


viewMuscle : Links Route -> Muscle -> Html msg
viewMuscle links muscle =
    viewBody links
        WordFor.muscle
        { main = [ muscle ], lesser = [] }
        [ viewWords links
            { title = LinkedText.viewTitle links (Word.definition Glossary.zone) "Zone"
            , words = [ WordFor.zone (Zones.zoneOf muscle) ]
            }
        ]


viewBody : Links Route -> (Muscle -> Definition) -> Working Muscle -> List (Html msg) -> Html msg
viewBody links toWord muscles names =
    RowList.view (Html.div [ Attr.class "p-4" ] [ Body.view (toWord >> LinkedText.hrefOf links) muscles ] :: names)


viewNames : Links Route -> Zones -> List (Html msg)
viewNames links zones =
    case Zones.knownMuscles zones of
        Just muscles ->
            viewWorking links (Word.definition Glossary.muscle) "muscles" WordFor.muscle muscles

        Nothing ->
            viewWorking links (Word.definition Glossary.zone) "zones" WordFor.zone (Zones.toZones zones)


viewWorking : Links Route -> Definition -> String -> (part -> Definition) -> Working part -> List (Html msg)
viewWorking links word plural toWord { main, lesser } =
    [ ( Attr.class "bg-muscle-main", "Main " ++ plural, main )
    , ( Attr.class "bg-muscle-lesser", "Lesser " ++ plural, lesser )
    ]
        |> List.filter (\( _, _, parts ) -> not (List.isEmpty parts))
        |> List.map
            (\( colour, title, parts ) ->
                viewWords links
                    { title =
                        Html.span [ Attr.class "flex items-center gap-2" ]
                            [ Html.span [ Attr.class "size-3 shrink-0 rounded-swatch", colour ] []
                            , LinkedText.viewTitle links word title
                            ]
                    , words = List.map toWord parts
                    }
            )


viewWords : Links Route -> { title : Html msg, words : List Definition } -> Html msg
viewWords links { title, words } =
    RowList.fact { name = title, value = LinkedText.viewWords links words }
