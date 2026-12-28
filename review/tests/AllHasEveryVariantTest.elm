module AllHasEveryVariantTest exposing (suite)

import AllHasEveryVariant exposing (rule)
import Review.Test
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "AllHasEveryVariant"
        [ test "reports a variant that is missing, also of a type from another module" <|
            \_ ->
                [ kinds, "module A exposing (allKinds)\nimport Kind exposing (Kind(..))\nallKinds : List Kind\nallKinds =\n    [ WarmUp ]\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectErrorsForModules
                        [ ( "A"
                          , [ Review.Test.error
                                { message = "`allKinds` lacks Main"
                                , details = [ "Add what is missing, or give the list a name that does not start with “all”." ]
                                , under = "allKinds"
                                }
                                |> Review.Test.atExactly { start = { row = 4, column = 1 }, end = { row = 4, column = 9 } }
                            ]
                          )
                        ]
        , test "finds the variants that hold something, and in lists put together" <|
            \_ ->
                [ kinds, "module A exposing (allKinds)\nimport Kind exposing (Kind(..))\nallKinds : List Kind\nallKinds =\n    [ WarmUp ] ++ List.map Main [ 1 ]\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectNoErrors
        , test "leaves lists with another name alone" <|
            \_ ->
                [ kinds, "module A exposing (some)\nimport Kind exposing (Kind(..))\nsome : List Kind\nsome =\n    [ WarmUp ]\n" ]
                    |> Review.Test.runOnModules rule
                    |> Review.Test.expectNoErrors
        ]


kinds : String
kinds =
    "module Kind exposing (Kind(..))\ntype Kind = WarmUp | Main Int\n"
