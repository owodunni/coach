module Library.StorageTest exposing (suite)

import Expect
import Json.Decode as Decode
import Library.Storage as Storage
import Test exposing (Test)


suite : Test
suite =
    Test.describe "Library.Storage"
        [ Test.test "a first launch is one with nothing saved" <|
            \() -> isFirstLaunchWith [] |> Expect.equal True
        , Test.test "a downloaded library does not end the first launch" <|
            \() -> isFirstLaunchWith [ ( "library", "{}" ) ] |> Expect.equal True
        , Test.describe "it is not the first launch after"
            (List.map
                (\( what, name, content ) ->
                    Test.test what <|
                        \() -> isFirstLaunchWith [ ( name, content ) ] |> Expect.equal False
                )
                [ ( "Today picked from the library", "choices", """{ "date": "2026-01-05", "workouts": [], "blocks": [], "changed": null }""" )
                , ( "Today picked in the first version, without blocks", "choices", """{ "date": "2026-01-05", "workouts": ["cindy"] }""" )
                , ( "Today showed a workout", "history", """[{ "date": "2026-01-05", "recommended": { "id": "cindy", "name": "Cindy" }, "shownBlocks": [], "done": [] }]""" )
                , ( "a filter", "filter", """{ "filter": null, "equipment": ["barbell"], "favourites": [] }""" )
                , ( "a favourite", "preferences", """{ "favourites": [{ "id": "run" }], "avoided": [] }""" )
                , ( "an explanation", "explained", """["explain-exercise"]""" )
                , ( "a remix that was deleted", "own", """{ "lastId": 1, "exercises": [], "blocks": [], "workouts": [] }""" )
                , ( "a history that cannot be read", "history", "null" )
                , ( "results that cannot be read", "results", "null" )
                ]
            )
        ]


{-| As `storage.ts` gives it. Of two fields with the same name, the last counts.
-}
isFirstLaunchWith : List ( String, String ) -> Bool
isFirstLaunchWith saved =
    ([ ( "library", "null" )
     , ( "own", """{ "lastId": 0, "exercises": [], "blocks": [], "workouts": [] }""" )
     , ( "choices", "null" )
     , ( "history", "[]" )
     , ( "results", "[]" )
     , ( "filter", "null" )
     , ( "preferences", "null" )
     , ( "explained", "null" )
     ]
        ++ saved
    )
        |> List.map (\( name, content ) -> "\"" ++ name ++ "\":" ++ content)
        |> String.join ","
        |> (\fields -> "{" ++ fields ++ "}")
        |> Decode.decodeString Decode.value
        |> Result.map (Storage.decodeSaved [] >> Storage.isFirstLaunch)
        |> Result.withDefault False
