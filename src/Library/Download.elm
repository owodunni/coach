module Library.Download exposing (Problem, Read, read)

{-| The library as the server sends it. What the app cannot read is left out, so that one mistake
does not take the other workouts with it.
-}

import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Json exposing (Unlinked)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode exposing (Value)
import Library.Collection exposing (Collection)
import Set exposing (Set)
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
    , isRetired : Bool
    , content : Value
    }


{-| Before the library had equipment or its groups, it used what the app itself knew.
-}
read : List Equipment -> Value -> Result Decode.Error Read
read builtInEquipment =
    Decode.decodeValue
        (Decode.map5 (readItems builtInEquipment)
            (Decode.maybe (Decode.field "groups" (Decode.list itemDecoder)))
            (Decode.maybe (Decode.field "equipment" (Decode.list itemDecoder)))
            (Decode.field "exercises" (Decode.list itemDecoder))
            (Decode.field "blocks" (Decode.list itemDecoder))
            (Decode.field "workouts" (Decode.list itemDecoder))
        )


itemDecoder : Decoder Item
itemDecoder =
    Decode.map3 Item
        (Decode.field "id" Decode.string)
        (Decode.field "retired" Decode.bool)
        Decode.value


readItems : List Equipment -> Maybe (List Item) -> Maybe (List Item) -> List Item -> List Item -> List Item -> Read
readItems builtInEquipment groupItems equipmentItems exerciseItems blockItems workoutItems =
    let
        ( groups, unreadableGroups ) =
            groupItems
                |> Maybe.map (readEach "groups" Exercises.Json.groupDecoder)
                |> Maybe.withDefault ( List.map .group builtInEquipment, [] )

        ( equipment, unreadableEquipment ) =
            equipmentItems
                |> Maybe.map (readEach "equipment" (Exercises.Json.equipmentDecoder groups))
                |> Maybe.withDefault ( builtInEquipment, [] )

        ( unlinked, unreadableExercises ) =
            readEach "exercises" (Exercises.Json.decoder equipment) exerciseItems

        exercises : List Exercise
        exercises =
            Exercises.Json.link [] unlinked

        ( blocks, unreadableBlocks ) =
            readEach "blocks" (Workouts.Json.blockDecoder (Exercises.Json.oneOf "equipment" .id equipment) exercises) blockItems

        ( workouts, unreadableWorkouts ) =
            readEach "workouts" (Workouts.Json.decoder blocks) workoutItems

        ( retiredEquipment, offeredEquipment ) =
            List.partition (isRetiredIn (Maybe.withDefault [] equipmentItems)) equipment

        ( retiredExercises, offeredExercises ) =
            List.partition (isRetiredIn exerciseItems) exercises

        ( retiredBlocks, offeredBlocks ) =
            List.partition (isRetiredIn blockItems) blocks

        ( retiredWorkouts, offeredWorkouts ) =
            List.partition (isRetiredIn workoutItems) workouts
    in
    { collection =
        { equipment = offeredEquipment
        , exercises = offeredExercises
        , blocks = offeredBlocks
        , workouts = offeredWorkouts
        , retired = { equipment = retiredEquipment, exercises = retiredExercises, blocks = retiredBlocks, workouts = retiredWorkouts }
        }
    , problems = unreadableGroups ++ unreadableEquipment ++ unreadableExercises ++ List.filterMap (unlinkedProblem exercises) unlinked ++ unreadableBlocks ++ unreadableWorkouts
    }


isRetiredIn : List Item -> { a | id : String } -> Bool
isRetiredIn items =
    let
        retired : Set String
        retired =
            List.filter .isRetired items |> List.map .id |> Set.fromList
    in
    \{ id } -> Set.member id retired


unlinkedProblem : List Exercise -> Unlinked -> Maybe Problem
unlinkedProblem linked { exercise } =
    if List.any (.id >> (==) exercise.id) linked then
        Nothing

    else
        Just
            { collection = "exercises"
            , id = exercise.id
            , detail = "One of its skills is missing, or needs this exercise itself."
            }


readEach : String -> Decoder a -> List Item -> ( List a, List Problem )
readEach collection decoder =
    List.foldr
        (\{ id, content } ( found, problems ) ->
            case Decode.decodeValue decoder content of
                Ok item ->
                    ( item :: found, problems )

                Err error ->
                    ( found, { collection = collection, id = id, detail = Decode.errorToString error } :: problems )
        )
        ( [], [] )
