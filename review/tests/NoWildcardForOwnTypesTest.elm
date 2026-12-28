module NoWildcardForOwnTypesTest exposing (suite)

import NoWildcardForOwnTypes exposing (rule)
import Review.Test
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "NoWildcardForOwnTypes"
        [ test "reports a wildcard beside a variant from another module" <|
            \_ ->
                [ route, "module A exposing (a)\nimport Route exposing (Route(..))\na route =\n    case route of\n        Today -> 1\n        _ -> 2\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectErrorsForModules [ ( "A", [ hides "_" ] ) ]
        , test "reports one inside a Just" <|
            \_ ->
                [ route, "module A exposing (a)\nimport Route\na route =\n    case route of\n        Just Route.Today -> 1\n        Just _ -> 2\n        Nothing -> 3\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectErrorsForModules [ ( "A", [ hides "_" |> Review.Test.atExactly { start = { row = 6, column = 14 }, end = { row = 6, column = 15 } } ] ) ]
        , test "reports one inside a variant that holds one of ours, also of a type that is not ours" <|
            \_ ->
                [ route, "module A exposing (a)\nimport Route\na route =\n    case route of\n        Ok (Route.Shown Route.Now) -> 1\n        Ok (Route.Shown _) -> 2\n        Ok Route.Today -> 3\n        Ok (Route.Workout _) -> 4\n        Err _ -> 5\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectErrorsForModules [ ( "A", [ hides "_" |> Review.Test.atExactly { start = { row = 6, column = 25 }, end = { row = 6, column = 26 } } ] ) ]
        , test "reports one beside a variant of the same module" <|
            \_ ->
                "module A exposing (a)\ntype Phase = Work | Rest\na phase =\n    case phase of\n        Work -> 1\n        _ -> 2\n"
                    |> Review.Test.run rule
                    |> Review.Test.expectErrors [ hides "_" ]
        , test "allows naming them all, a name for the rest, and a wildcard beside what is not ours" <|
            \_ ->
                [ route, "module A exposing (a)\nimport Route exposing (Route(..))\na route count =\n    case route of\n        Today -> 1\n        workout -> case count of\n            Just 0 -> open workout\n            _ -> 2\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectNoErrors
        ]


route : String
route =
    "module Route exposing (Route(..))\ntype Route = Today | Workout String | Shown When\ntype When = Now | Later\n"


hides : String -> Review.Test.ExpectedError
hides wildcard =
    Review.Test.error
        { message = "This hides the variants that are not named"
        , details = [ "Name every one of them, so that the compiler asks what to do with a new one." ]
        , under = wildcard
        }
