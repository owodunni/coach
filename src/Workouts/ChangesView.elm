module Workouts.ChangesView exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Optional as Optional
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Workouts.Attempt as Attempt exposing (Attempt)


view : Links Route -> Attempt -> Html msg
view links attempt =
    Optional.unless (List.isEmpty attempt.changes)
        (Html.ul [ Attr.class "pb-1 text-detail" ]
            (Attempt.changesInWords attempt
                |> List.map (LinkedText.view links >> Html.li [])
            )
        )
