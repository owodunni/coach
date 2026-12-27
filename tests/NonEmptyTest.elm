module NonEmptyTest exposing (suite)

import Expect
import Fuzz
import NonEmpty
import Test exposing (Test)


suite : Test
suite =
    Test.describe "NonEmpty"
        [ Test.fuzz2 Fuzz.int (Fuzz.list Fuzz.int) "gets every item in order, then starts over" <|
            \first others ->
                List.range 0 (2 * List.length others + 1)
                    |> List.map (\index -> NonEmpty.getCycling index ( first, others ))
                    |> Expect.equal ((first :: others) ++ (first :: others))
        , Test.fuzz2 Fuzz.int (Fuzz.list Fuzz.int) "what was added comes last" <|
            \item others ->
                NonEmpty.add item ( item + 1, others )
                    |> NonEmpty.last
                    |> Expect.equal item
        ]
