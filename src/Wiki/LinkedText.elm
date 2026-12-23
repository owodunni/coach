module Wiki.LinkedText exposing (view, viewName)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Wiki.Links as Links exposing (Links, Piece(..))


view : Links Route -> String -> List (Html msg)
view links text =
    Links.addTo text links
        |> List.map
            (\piece ->
                case piece of
                    Text plain ->
                        Html.text plain

                    Link mention route ->
                        viewLink route mention
            )


viewName : Links Route -> { name : String, shownAs : String } -> Html msg
viewName links { name, shownAs } =
    Links.find name links
        |> Maybe.map (\route -> viewLink route shownAs)
        |> Maybe.withDefault (Html.text shownAs)


viewLink : Route -> String -> Html msg
viewLink route text =
    Html.a [ Attr.href (Route.toHref route), Attr.class "underline decoration-1 underline-offset-4" ] [ Html.text text ]
