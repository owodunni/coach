module Pressing exposing (called, press)

import Html.Attributes
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)


press : List Selector -> Query.Single msg -> Result String msg
press which =
    Query.find (Selector.tag "button" :: which) >> Event.simulate Event.click >> Event.toResult


called : String -> Selector
called label =
    Selector.attribute (Html.Attributes.attribute "aria-label" label)
