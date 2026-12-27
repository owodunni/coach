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
import Wiki.Word as Word exposing (Definition, Word)
import Wiki.WordFor as WordFor


{-| The drawing leads to the words below it, so to a zone when that is all we know.
-}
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
        case Zones.knownMuscles named of
            Just known ->
                viewBody links (WordFor.muscle >> Word.definition) muscles (viewWorking links Glossary.muscle "muscles" WordFor.muscle known)

            Nothing ->
                viewBody links (Zones.zoneOf >> WordFor.zone >> Word.definition) muscles (viewWorking links Glossary.zone "zones" WordFor.zone (Zones.toZones named))


viewZone : Links Route -> Zone -> Html msg
viewZone links zone =
    let
        muscles : List Muscle
        muscles =
            Zones.musclesOf zone
    in
    viewPlace links muscles (viewWords links (LinkedText.viewTitle links (Word.definition Glossary.muscle) "Muscles") WordFor.muscle muscles)


viewMuscle : Links Route -> Muscle -> Html msg
viewMuscle links muscle =
    viewPlace links [ muscle ] (viewWords links (LinkedText.viewTitle links (Word.definition Glossary.zone) "Zone") WordFor.zone [ Zones.zoneOf muscle ])


viewPlace : Links Route -> List Muscle -> Html msg -> Html msg
viewPlace links muscles names =
    viewBody links (WordFor.muscle >> Word.definition) { main = muscles, lesser = [] } [ names ]


viewBody : Links Route -> (Muscle -> Definition) -> Working Muscle -> List (Html msg) -> Html msg
viewBody links toWord muscles names =
    RowList.view (Html.div [ Attr.class "p-4" ] [ Body.view (toWord >> LinkedText.hrefOf links) muscles ] :: names)


viewWorking : Links Route -> Word meaning -> String -> (part -> Word part) -> Working part -> List (Html msg)
viewWorking links word plural toWord { main, lesser } =
    [ ( Attr.class "bg-muscle-main", "Main " ++ plural, main )
    , ( Attr.class "bg-muscle-lesser", "Lesser " ++ plural, lesser )
    ]
        |> List.filter (\( _, _, parts ) -> not (List.isEmpty parts))
        |> List.map
            (\( colour, title, parts ) ->
                viewWords links
                    (Html.span [ Attr.class "flex items-center gap-2" ]
                        [ Html.span [ Attr.class "size-3 shrink-0 rounded-swatch", colour ] []
                        , LinkedText.viewTitle links (Word.definition word) title
                        ]
                    )
                    toWord
                    parts
            )


viewWords : Links Route -> Html msg -> (part -> Word part) -> List part -> Html msg
viewWords links title toWord parts =
    RowList.fact { name = title, value = LinkedText.viewWords links (List.map (toWord >> Word.definition) parts) }
