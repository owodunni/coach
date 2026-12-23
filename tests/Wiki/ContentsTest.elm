module Wiki.ContentsTest exposing (suite)

import Exercises.Library
import Expect
import Fuzzers
import Route
import Test exposing (Test)
import Timer.Format as Format
import Wiki.Contents as Contents
import Wiki.Examples
import Wiki.Library
import Wiki.Links as Links exposing (Piece(..))


suite : Test
suite =
    Test.describe "Wiki.Contents"
        [ Test.fuzz Fuzzers.format "what explains a format never mentions an exercise by accident" <|
            \format ->
                Contents.links { introduction = Wiki.Examples.introduction, sections = Wiki.Library.sections, exercises = Exercises.Library.all }
                    |> Links.addTo (Format.explain format)
                    |> List.filterMap
                        (\piece ->
                            case piece of
                                Link mention (Route.Exercise _) ->
                                    Just mention

                                _ ->
                                    Nothing
                        )
                    |> Expect.equal []
        ]
