module Library.PageTest exposing (suite)

import Exercises.Library
import Expect
import Fuzz
import Library.Entry exposing (Topic(..))
import Library.Page as Page exposing (Model, Msg(..))
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector exposing (Selector)
import Wiki.Examples
import Wiki.Library


suite : Test
suite =
    Test.describe "Library.Page"
        [ Test.fuzz Fuzz.string "searches for what you type" <|
            \query ->
                view Page.init
                    |> Query.find [ Selector.tag "input" ]
                    |> Event.simulate (Event.input query)
                    |> Event.expect (QueryTyped query)
        , Test.fuzz (Fuzz.oneOfValues [ ( "All", Nothing ), ( "Exercises", Just Exercise ), ( "Words", Just Word ) ]) "shows what you tap" <|
            \( label, topic ) ->
                view Page.init
                    |> Query.find [ Selector.tag "button", Selector.containing [ Selector.exactText label ] ]
                    |> Event.simulate Event.click
                    |> Event.expect (TopicChosen topic)
        , Test.test "says of each entry whether it is an exercise or a word" <|
            \() ->
                view Page.init
                    |> Expect.all
                        [ Query.find (row "Burpees") >> Query.has [ Selector.exactText "Exercise" ]
                        , Query.find (row "AMRAP") >> Query.has [ Selector.exactText "Word" ]
                        ]
        , Test.test "shows only exercises, without saying so in each row" <|
            \() ->
                after [ TopicChosen (Just Exercise) ]
                    |> Expect.all
                        [ Query.find (row "Burpees") >> Query.hasNot [ Selector.exactText "Exercise" ]
                        , Query.hasNot [ Selector.exactText "AMRAP" ]
                        ]
        , Test.test "shows only words, without saying so in each row" <|
            \() ->
                after [ TopicChosen (Just Word) ]
                    |> Expect.all
                        [ Query.find (row "AMRAP") >> Query.hasNot [ Selector.exactText "Word" ]
                        , Query.hasNot [ Selector.exactText "Burpees" ]
                        ]
        , Test.fuzz (Fuzz.oneOfValues [ [], [ QueryTyped " " ], [ TopicChosen (Just Word) ] ]) "offers the introduction" <|
            \messages ->
                after messages |> Query.has (row "The language of CrossFit")
        , Test.fuzz (Fuzz.oneOfValues [ [ QueryTyped "rep" ], [ TopicChosen (Just Exercise) ] ]) "leaves out the introduction when you search or show only exercises" <|
            \messages ->
                after messages |> Query.hasNot (row "The language of CrossFit")
        , Test.fuzz (Fuzz.oneOfValues [ ( Nothing, "No exercise or word matches." ), ( Just Exercise, "No exercise matches." ), ( Just Word, "No word matches." ) ]) "says so when nothing matches" <|
            \( topic, message ) ->
                after [ TopicChosen topic, QueryTyped "xyzzy" ]
                    |> Query.has [ Selector.exactText message ]
        ]


row : String -> List Selector
row title =
    [ Selector.tag "a", Selector.containing [ Selector.exactText title ] ]


after : List Msg -> Query.Single Msg
after =
    List.foldl Page.update Page.init >> view


view : Model -> Query.Single Msg
view =
    Page.view { introduction = Wiki.Examples.introduction, sections = Wiki.Library.sections, exercises = Exercises.Library.all }
        >> Query.fromHtml
