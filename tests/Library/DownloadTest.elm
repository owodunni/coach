module Library.DownloadTest exposing (suite)

import Exercises.Equipment
import Exercises.EquipmentLibrary as Equipment
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Exercises.Library
import Expect
import Fuzz
import Fuzzers
import Id
import Json.Decode as Decode
import Json.Encode as Encode exposing (Value)
import Library.Collection as Collection exposing (Collection, Items)
import Library.Download as Download exposing (Place(..), Problem, Read)
import NonEmpty
import Test exposing (Test)
import Workouts.Json
import Workouts.Library
import Workouts.Prescription as Prescription


suite : Test
suite =
    Test.describe "Library.Download"
        [ Test.test "the library that the app comes with survives being sent" <|
            \() ->
                sent { equipment = Equipment.all, exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all }
                    |> read
                    |> Expect.equal (Ok { collection = everything, problems = [] })
        , Test.fuzz (Fuzzers.block (Fuzz.oneOfValues Exercises.Library.all)) "any block survives being sent" <|
            \block ->
                sent { equipment = Equipment.all, exercises = Exercises.Library.all, blocks = [ block ], workouts = [] }
                    |> read
                    |> Result.map (.collection >> .blocks)
                    |> Expect.equal (Ok [ block ])
        , Test.test "leaves out what it cannot read, and keeps the others" <|
            \() ->
                library
                    [ item "plank" False (exercise "plank" []), item "odd" False [ ( "name", Encode.string "Odd" ) ] ]
                    [ item "rows" False [] ]
                    |> read
                    |> Result.map (\{ collection, problems } -> ( List.map (.id >> Id.toString) collection.exercises, List.map itemOf problems ))
                    |> Expect.equal (Ok ( [ "plank" ], [ "odd", "rows" ] ))
        , Test.test "finds a skill further down the list" <|
            \() ->
                library [ item "toes-to-bar" False (exercise "toes-to-bar" [ "knee-raise" ]), item "knee-raise" False (exercise "knee-raise" []) ] []
                    |> read
                    |> Result.map .problems
                    |> Expect.equal (Ok [])
        , Test.test "leaves out exercises that need each other, or one that is missing" <|
            \() ->
                library
                    [ item "one" False (exercise "one" [ "other" ])
                    , item "other" False (exercise "other" [ "one" ])
                    , item "third" False (exercise "third" [ "missing" ])
                    ]
                    []
                    |> read
                    |> Result.map (\{ collection, problems } -> ( List.map (.id >> Id.toString) collection.exercises, List.map itemOf problems ))
                    |> Expect.equal (Ok ( [], [ "one", "other", "third" ] ))
        , Test.test "finds a retired exercise, but does not list it" <|
            \() ->
                library [ item "plank" True (exercise "plank" []) ] []
                    |> read
                    |> Result.map (.collection >> (\collection -> ( collection.exercises, Collection.findExercise (Id.fromString "plank") collection |> Maybe.map (.id >> Id.toString) )))
                    |> Expect.equal (Ok ( [], Just "plank" ))
        , Test.test "reads exercises from before the library had equipment" <|
            \() ->
                library [ item "pull-up" False (exercise "pull-up" [] |> needing "pull-up-bar") ] []
                    |> read
                    |> Result.map (\{ collection } -> ( collection.equipment, List.concatMap .equipment collection.exercises ))
                    |> Expect.equal (Ok ( Equipment.all, [ Equipment.pullUpBar ] ))
        , Test.test "reads equipment that the app did not know, and leaves out what needs any that is missing" <|
            \() ->
                Encode.object
                    [ ( "equipment"
                      , Encode.list identity
                            [ item "yoke" False [ ( "name", Encode.string "Yoke" ), ( "group", Encode.string "oddObjects" ) ]
                            , item "odd" False [ ( "name", Encode.string "Odd" ), ( "group", Encode.string "from the future" ) ]
                            ]
                      )
                    , ( "exercises"
                      , Encode.list identity
                            [ item "yoke-carry" False (exercise "Yoke carry" [] |> needing "yoke")
                            , item "odd-carry" False (exercise "Odd carry" [] |> needing "odd")
                            ]
                      )
                    , ( "blocks", Encode.list identity [] )
                    , ( "workouts", Encode.list identity [] )
                    ]
                    |> read
                    |> Result.map (\{ collection, problems } -> ( List.map (.id >> Id.toString) collection.equipment, List.map (.id >> Id.toString) collection.exercises, List.map itemOf problems ))
                    |> Expect.equal (Ok ( [ "yoke" ], [ "yoke-carry" ], [ "odd", "odd-carry" ] ))
        , Test.test "shows equipment in the groups of the server, in their order" <|
            \() ->
                let
                    group : String -> Int -> String -> Value
                    group id position name =
                        item id False [ ( "name", Encode.string name ), ( "position", Encode.int position ) ]

                    in_ : String -> String -> Value
                    in_ groupId id =
                        item id False [ ( "name", Encode.string id ), ( "group", Encode.string groupId ) ]
                in
                Encode.object
                    [ ( "groups", Encode.list identity [ group "recovery" 7 "For recovery", group "freeWeights" 1 "Weights", group "empty" 2 "Empty" ] )
                    , ( "equipment", Encode.list identity [ in_ "recovery" "roller", in_ "freeWeights" "barbell" ] )
                    , ( "exercises", Encode.list identity [] )
                    , ( "blocks", Encode.list identity [] )
                    , ( "workouts", Encode.list identity [] )
                    ]
                    |> read
                    |> Result.map (.collection >> .equipment >> Exercises.Equipment.byGroup >> List.map (Tuple.mapBoth .name (List.map (.id >> Id.toString))))
                    |> Expect.equal (Ok [ ( "Weights", [ "barbell" ] ), ( "For recovery", [ "roller" ] ) ])
        , Test.test "refuses a number that would keep the clock busy forever" <|
            \() ->
                canReadAfter "\"seconds\":1200" "\"seconds\":1200000000" "cindy"
                    |> Expect.equal False
        , Test.test "reads a load in whole and half kilos, and nothing between or beyond" <|
            \() ->
                [ "22.5", "43", "1", "500", "22.3", "0.5", "500.5" ]
                    |> List.map canReadFranAt
                    |> Expect.equal [ True, True, True, True, False, False, False ]
        , Test.test "reads a distance with and without another for women, but not a wrong one" <|
            \() ->
                [ "\"count\":400", "\"count\":400,\"women\":350", "\"count\":400,\"women\":0", "\"count\":400,\"women\":\"350\"" ]
                    |> List.map (\distance -> canReadAfter "\"count\":400" distance "helen")
                    |> Expect.equal [ True, True, False, False ]
        , Test.test "reads how much of a substitute to do, but nothing impossible or for another exercise" <|
            \() ->
                [ "\"single-under\":1.25", "\"single-under\":0", "\"single-under\":\"2\"", "\"plank\":2" ]
                    |> List.map (\timesAsMuch -> canReadAfter "\"single-under\":2" timesAsMuch "double-under")
                    |> Expect.equal [ True, False, False, False ]
        , Test.test "reads the one rest of a format from before it could have several" <|
            \() ->
                readAfter "\"rests\":[90]," ""
                    |> Result.map .collection
                    |> Expect.equal (Ok everything)
        , Test.test "reads an option once, however often it is there" <|
            \() ->
                readAfter "\"exercise\":\"run\"" "\"exercise\":\"run\",\"otherOptions\":[\"burpee\",\"run\",\"burpee\"]"
                    |> Result.map (.collection >> .blocks >> List.concatMap (.prescription >> Prescription.allSets) >> List.map (.options >> NonEmpty.map (.id >> Id.toString)) >> List.filter (Tuple.first >> (==) "run") >> List.all ((==) ( "run", [ "burpee" ] )))
                    |> Expect.equal (Ok True)
        ]


itemOf : Problem -> String
itemOf { place } =
    case place of
        WholeLibrary ->
            ""

        Item _ id ->
            id


canReadFranAt : String -> Bool
canReadFranAt kilograms =
    canReadAfter "\"men\":43" ("\"men\":" ++ kilograms) "fran"


canReadAfter : String -> String -> String -> Bool
canReadAfter before after id =
    readAfter before after
        |> Result.map (.problems >> List.map itemOf >> List.member id >> not)
        |> Result.withDefault False


readAfter : String -> String -> Result Decode.Error Read
readAfter before after =
    Encode.encode 0 (sent { equipment = Equipment.all, exercises = Exercises.Library.all, blocks = Workouts.Library.blocks, workouts = Workouts.Library.all })
        |> String.replace before after
        |> Decode.decodeString Decode.value
        |> Result.andThen read


read : Value -> Result Decode.Error Read
read =
    Download.read Equipment.all


everything : Collection
everything =
    { equipment = Equipment.all
    , exercises = List.filter (hasSkills >> not) Exercises.Library.all ++ List.filter hasSkills Exercises.Library.all
    , blocks = Workouts.Library.blocks
    , workouts = Workouts.Library.all
    , retired = { equipment = [], exercises = [], blocks = [], workouts = [] }
    }


hasSkills : Exercise -> Bool
hasSkills { skills } =
    not (List.isEmpty skills)


library : List Value -> List Value -> Value
library exercises workouts =
    Encode.object [ ( "exercises", Encode.list identity exercises ), ( "blocks", Encode.list identity [] ), ( "workouts", Encode.list identity workouts ) ]


item : String -> Bool -> List ( String, Value ) -> Value
item id isRetired content =
    Encode.object (( "id", Encode.string id ) :: ( "retired", Encode.bool isRetired ) :: content)


exercise : String -> List String -> List ( String, Value )
exercise name skills =
    [ ( "name", Encode.string name )
    , ( "equipment", Encode.list Encode.string [] )
    , ( "summary", Encode.string "" )
    , ( "steps", Encode.list Encode.string [] )
    , ( "skills", Encode.list Encode.string skills )
    , ( "scalings", Encode.list Encode.string [] )
    , ( "substitutes", Encode.list Encode.string [] )
    ]


{-| As the server sends it: its own columns are beside those of the item.
-}
sent : Items -> Value
sent { equipment, exercises, blocks, workouts } =
    Encode.object
        [ ( "equipment", Encode.list (Exercises.Json.encodeEquipment >> withColumns) equipment )
        , ( "exercises", Encode.list (Exercises.Json.encode >> withColumns) exercises )
        , ( "blocks", Encode.list (Workouts.Json.encodeBlock >> withColumns) blocks )
        , ( "workouts", Encode.list (Workouts.Json.encode >> withColumns) workouts )
        ]


withColumns : Value -> Value
withColumns content =
    Decode.decodeValue (Decode.keyValuePairs Decode.value) content
        |> Result.withDefault []
        |> (::) ( "retired", Encode.bool False )
        |> Encode.object


needing : String -> List ( String, Value ) -> List ( String, Value )
needing equipment fields =
    fields ++ [ ( "equipment", Encode.list Encode.string [ equipment ] ) ]
