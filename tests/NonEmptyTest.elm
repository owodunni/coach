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
        , Test.fuzz2 Fuzz.int (Fuzz.list Fuzz.int) "removes what was added, and never the only one" <|
            \item others ->
                ( item, others )
                    |> NonEmpty.add item
                    |> Expect.all
                        [ NonEmpty.last >> Expect.equal item
                        , NonEmpty.removeAt (1 + List.length others) >> Expect.equal (Just ( item, others ))
                        , \_ -> NonEmpty.removeAt 0 ( item, [] ) |> Expect.equal Nothing
                        ]
        , Test.fuzz3 Fuzz.int (Fuzz.list Fuzz.int) (Fuzz.intRange 0 10) "changes the item at one place only" <|
            \first others index ->
                NonEmpty.updateAt index 1000 ( first, others )
                    |> NonEmpty.toList
                    |> Expect.equal (List.take index (first :: others) ++ (List.drop index (first :: others) |> List.take 1 |> List.map (\_ -> 1000)) ++ List.drop (index + 1) (first :: others))
        ]
