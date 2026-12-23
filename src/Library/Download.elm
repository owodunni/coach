module Library.Download exposing (Problem, Read, encode, read)

{-| The library as the server sends it. What the app cannot read is left out, so that one mistake
does not take the other workouts with it.
-}

import Exercises.Exercise exposing (Exercise)
import Exercises.Json exposing (Unlinked)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Library.Collection exposing (Collection, Items)
import Workouts.Json


type alias Read =
    { collection : Collection
    , problems : List Problem
    }


type alias Problem =
    { collection : String
    , id : String
    , detail : String
    }


type alias Item =
    { id : String
    , isActive : Bool
    , content : Value
    }


read : Value -> Result Decode.Error Read
read =
    Decode.decodeValue
        (Decode.map3 readItems
            (Decode.field "exercises" (Decode.list itemDecoder))
            (Decode.field "blocks" (Decode.list itemDecoder))
            (Decode.field "workouts" (Decode.list itemDecoder))
        )


itemDecoder : Decoder Item
itemDecoder =
    Decode.map3 Item
        (Decode.field "id" Decode.string)
        (Decode.field "status" Decode.string |> Decode.map ((==) "active"))
        (Decode.field "content" Decode.value)


readItems : List Item -> List Item -> List Item -> Read
readItems exerciseItems blockItems workoutItems =
    let
        ( unlinked, unreadableExercises ) =
            readEach "exercises" Exercises.Json.decoder exerciseItems

        exercises : List Exercise
        exercises =
            Exercises.Json.link [] unlinked

        ( blocks, unreadableBlocks ) =
            readEach "blocks" (Workouts.Json.blockDecoder exercises) blockItems

        ( workouts, unreadableWorkouts ) =
            readEach "workouts" (Workouts.Json.decoder blocks) workoutItems

        ( activeExercises, retiredExercises ) =
            List.partition (isActiveIn exerciseItems) exercises

        ( activeBlocks, retiredBlocks ) =
            List.partition (isActiveIn blockItems) blocks

        ( activeWorkouts, retiredWorkouts ) =
            List.partition (isActiveIn workoutItems) workouts
    in
    { collection =
        { exercises = activeExercises
        , blocks = activeBlocks
        , workouts = activeWorkouts
        , retired = { exercises = retiredExercises, blocks = retiredBlocks, workouts = retiredWorkouts }
        }
    , problems = unreadableExercises ++ List.filterMap (unlinkedProblem exercises) unlinked ++ unreadableBlocks ++ unreadableWorkouts
    }


isActiveIn : List Item -> { a | id : String } -> Bool
isActiveIn items { id } =
    List.any (\item -> item.id == id && item.isActive) items


unlinkedProblem : List Exercise -> Unlinked -> Maybe Problem
unlinkedProblem linked { id } =
    if List.any (\exercise -> exercise.id == id) linked then
        Nothing

    else
        Just
            { collection = "exercises"
            , id = id
            , detail = "One of its skills or substitutes is missing, or needs this exercise itself."
            }


readEach : String -> Decoder { a | id : String } -> List Item -> ( List { a | id : String }, List Problem )
readEach collection decoder =
    List.foldr
        (\{ id, content } ( found, problems ) ->
            case Decode.decodeValue decoder content of
                Ok item ->
                    if item.id == id then
                        ( item :: found, problems )

                    else
                        ( found, { collection = collection, id = id, detail = "Its content has another id, “" ++ item.id ++ "”." } :: problems )

                Err error ->
                    ( found, { collection = collection, id = id, detail = Decode.errorToString error } :: problems )
        )
        ( [], [] )


{-| Writes a library as the server would send it.
-}
encode : Items -> Value
encode { exercises, blocks, workouts } =
    Encode.object
        [ ( "exercises", Encode.list (encodeItem Exercises.Json.encode) exercises )
        , ( "blocks", Encode.list (encodeItem Workouts.Json.encodeBlock) blocks )
        , ( "workouts", Encode.list (encodeItem Workouts.Json.encode) workouts )
        ]


encodeItem : ({ a | id : String } -> Value) -> { a | id : String } -> Value
encodeItem encodeContent item =
    Encode.object
        [ ( "id", Encode.string item.id )
        , ( "status", Encode.string "active" )
        , ( "content", encodeContent item )
        ]
