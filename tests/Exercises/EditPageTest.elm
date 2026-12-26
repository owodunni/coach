module Exercises.EditPageTest exposing (suite)

import Exercises.EditPage as Page exposing (Effect(..), Msg(..))
import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Skill(..))
import Exercises.Library as Exercises
import Expect
import Fuzz
import Json.Encode as Encode
import Test exposing (Test)
import Test.Html.Event as Event
import Test.Html.Query as Query
import Test.Html.Selector as Selector
import Wiki.Links as Links


suite : Test
suite =
    Test.describe "Exercises.EditPage"
        [ Test.fuzz (Fuzz.oneOfValues Exercises.all) "saves an exercise as it was when nothing changed" <|
            \exercise ->
                Page.init exercise
                    |> Page.update SavePressed
                    |> Tuple.second
                    |> Expect.equal (Save exercise)
        , Test.test "makes a step of every line that says something" <|
            \() ->
                Page.init Exercises.airSquat
                    |> Page.update (StepsTyped "Sit down. \n\n  Stand up.\n")
                    |> Tuple.first
                    |> Page.update SavePressed
                    |> Tuple.second
                    |> Expect.equal (Save (withSteps [ "Sit down.", "Stand up." ] Exercises.airSquat))
        , Test.test "offers an exercise that needs this one as a substitute, but not as a skill" <|
            \() ->
                view [] (Page.init Exercises.hipHinge)
                    |> Query.findAll [ Selector.tag "select" ]
                    |> Expect.all
                        [ Query.index 3 >> Query.hasNot [ Selector.tag "option", Selector.exactText Exercises.deadlift.name ]
                        , Query.index 3 >> Query.has [ Selector.tag "option", Selector.exactText Exercises.airSquat.name ]
                        , Query.index 4 >> Query.has [ Selector.tag "option", Selector.exactText Exercises.deadlift.name ]
                        ]
        , Test.test "shows a skill that is no longer offered, and keeps it beside a new one" <|
            \() ->
                view [] (Page.init Exercises.doubleUnder)
                    |> Query.findAll [ Selector.tag "select" ]
                    |> Query.index 3
                    |> Event.simulate (Event.custom "change" (Encode.object [ ( "target", Encode.object [ ( "value", Encode.string "1" ) ] ) ]))
                    |> Event.toResult
                    |> Result.map
                        (\msg ->
                            case msg of
                                Changed { skills } ->
                                    List.map (\(Skill { id }) -> id) skills |> List.member Exercises.singleUnder.id

                                _ ->
                                    False
                        )
                    |> Expect.equal (Ok True)
        , Test.test "cannot be deleted while something uses it" <|
            \() ->
                view [ "Mine" ] (Page.init Exercises.airSquat |> Page.update DeletePressed |> Tuple.first)
                    |> Expect.all
                        [ Query.has [ Selector.text "used by Mine" ]
                        , Query.hasNot [ Selector.text "Yes, delete it" ]
                        ]
        ]


withSteps : List String -> { a | steps : List String } -> { a | steps : List String }
withSteps steps exercise =
    { exercise | steps = steps }


view : List String -> Page.Model -> Query.Single Msg
view usedBy model =
    Page.view (Links.fromNames []) { title = "Edit", usedBy = usedBy } { equipment = Equipment.all, offered = List.filter (.id >> (/=) Exercises.singleUnder.id) Exercises.all, known = Exercises.all } model
        |> Query.fromHtml
