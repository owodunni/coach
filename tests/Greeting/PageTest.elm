module Greeting.PageTest exposing (suite)

import Expect
import Fuzz exposing (Fuzzer)
import Fuzzers
import Greeting.Name as Name
import Greeting.Page as Page exposing (Effect(..), Model, Msg(..))
import Html.Attributes as Attr
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector


suite : Test
suite =
    Test.describe "Greeting.Page"
        [ Test.test "typing and submitting are what the form sends" <|
            \() ->
                Page.view Page.init
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.find [ Selector.tag "input" ] >> Event.simulate (Event.input "Ada") >> Event.expect (NameTyped "Ada")
                        , Query.find [ Selector.tag "form" ] >> Event.simulate Event.submit >> Event.expect Submitted
                        ]
        , Test.test "says so when no greeting came back, and lets you try again" <|
            \() ->
                after [ NameTyped "Ada", Submitted, BackendAnswered Nothing ]
                    |> Expect.all
                        [ Page.view >> Query.fromHtml >> Query.has [ Selector.text "Please try again" ]
                        , Page.update Submitted >> Tuple.second >> requestedName >> Expect.equal (Just "Ada")
                        ]
        , Test.fuzz Fuzzers.nameInput "submitting asks to greet the name typed" <|
            \input ->
                after [ NameTyped input ]
                    |> Page.update Submitted
                    |> Tuple.second
                    |> requestedName
                    |> Expect.equal (Name.fromInput input |> Maybe.map Name.toString)
        , Test.fuzz Fuzz.string "shows the greeting exactly as it came back" <|
            \greeting ->
                after [ NameTyped "Ada", Submitted, BackendAnswered (Just greeting) ]
                    |> Page.view
                    |> Query.fromHtml
                    |> Query.find [ Selector.attribute (Attr.attribute "role" "status") ]
                    |> Query.has [ Selector.exactText greeting ]
        , Test.fuzz messages "the button is enabled exactly when submitting asks for a greeting" <|
            \msgs ->
                let
                    model : Model
                    model =
                        after msgs

                    submittingDoesNothing : Bool
                    submittingDoesNothing =
                        Page.update Submitted model |> Tuple.second |> (==) NoEffect
                in
                Page.view model
                    |> Query.fromHtml
                    |> Query.find [ Selector.tag "button" ]
                    |> Query.has [ Selector.disabled submittingDoesNothing ]
        , Test.fuzz messages "never asks again while waiting for an answer" <|
            \msgs ->
                after (msgs ++ [ Submitted ])
                    |> Page.update Submitted
                    |> Tuple.second
                    |> Expect.equal NoEffect
        ]


after : List Msg -> Model
after =
    List.foldl (\msg -> Page.update msg >> Tuple.first) Page.init


requestedName : Effect -> Maybe String
requestedName effect =
    case effect of
        RequestGreeting name ->
            Just (Name.toString name)

        NoEffect ->
            Nothing


messages : Fuzzer (List Msg)
messages =
    Fuzz.list
        (Fuzz.oneOf
            [ Fuzz.map NameTyped (Fuzz.oneOf [ Fuzzers.blank, Fuzzers.nameInput ])
            , Fuzz.constant Submitted
            , Fuzz.map BackendAnswered (Fuzz.maybe Fuzz.string)
            ]
        )
