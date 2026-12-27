module Exercises.ZonesView exposing (view)

import Exercises.Body as Body
import Exercises.Exercise exposing (Exercise)
import Exercises.Muscle as Muscle exposing (Muscle)
import Exercises.Zones as Zones exposing (Working, Zones)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.RowList as RowList
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word exposing (Definition)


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
        RowList.view (Html.div [ Attr.class "p-4" ] [ Body.view muscles ] :: viewZones links (Zones.together each))


viewZones : Links Route -> Zones -> List (Html msg)
viewZones links zones =
    case Zones.knownMuscles zones of
        Just muscles ->
            viewNames links (Word.definition Glossary.muscle) "muscles" Muscle.name muscles

        Nothing ->
            viewNames links (Word.definition Glossary.zone) "zones" Zones.name (Zones.toZones zones)


viewNames : Links Route -> Definition -> String -> (part -> String) -> Working part -> List (Html msg)
viewNames links word plural toName { main, lesser } =
    [ ( Attr.class "bg-muscle-main", "Main " ++ plural, main )
    , ( Attr.class "bg-muscle-lesser", "Lesser " ++ plural, lesser )
    ]
        |> List.filter (\( _, _, parts ) -> not (List.isEmpty parts))
        |> List.map
            (\( colour, title, parts ) ->
                RowList.fact
                    { name =
                        Html.span [ Attr.class "flex items-center gap-2" ]
                            [ Html.span [ Attr.class "size-3 shrink-0 rounded-swatch", colour ] []
                            , LinkedText.viewTitle links word title
                            ]
                    , value = Html.text (List.map toName parts |> String.join ", ")
                    }
            )
