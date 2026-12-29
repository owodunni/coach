module Exercises.Json exposing (Unlinked, decoder, encode, encodeEquipment, encodeId, encodeMaybe, encodeNamed, encodeSources, encodeVideo, equipmentDecoder, fieldOr, groupDecoder, idDecoder, known, link, muscleId, nameDecoder, namedDecoder, oneOf, sourcesDecoder, videoDecoder, videoIdDecoder, zoneId)

{-| An exercise as it is saved and sent. It names its equipment and skills by
their id, so it needs the known equipment, and is only whole again once the skills are linked.
-}

import ById exposing (ById)
import Dict exposing (Dict)
import Exercises.Equipment exposing (Equipment, Group)
import Exercises.Exercise as Exercise exposing (Exercise, Skill(..), Substitute(..))
import Exercises.Muscle as Muscle exposing (Muscle(..))
import Exercises.Source as Source exposing (Source)
import Exercises.Video as Video exposing (Video)
import Exercises.Zones as Zones exposing (Working, Zone(..), Zones)
import Id exposing (ExerciseId, Id)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Named exposing (Named)


type alias Unlinked =
    { exercise : Exercise
    , skills : List ExerciseId
    }


{-| Apps from before a substitute could take more or less of it read only the ids.
-}
encode : Exercise -> Value
encode exercise =
    Encode.object
        [ ( "id", encodeId exercise.id )
        , ( "name", Encode.string exercise.name )
        , ( "equipment", Encode.list (.id >> encodeId) exercise.equipment )
        , ( "summary", Encode.string exercise.summary )
        , ( "steps", Encode.list Encode.string exercise.steps )
        , ( "skills", Encode.list (.id >> encodeId) (Exercise.skills exercise) )
        , ( "scalings", Encode.list Encode.string exercise.scalings )
        , ( "substitutes", Encode.list (\(Substitute _ id) -> encodeId id) exercise.substitutes )
        , ( "timesAsMuch", Encode.object (List.map (\(Substitute timesAsMuch id) -> ( Id.toString id, Encode.float timesAsMuch )) exercise.substitutes) )
        , ( "video", encodeVideo exercise.video )
        , ( "sources", encodeSources exercise.sources )
        , ( "zones", encodeMaybe (Zones.toZones >> encodeWorking zoneId) exercise.zones )
        , ( "muscles", encodeMaybe (encodeWorking muscleId) (exercise.zones |> Maybe.andThen Zones.knownMuscles) )
        ]


encodeVideo : Maybe Video -> Value
encodeVideo =
    encodeMaybe (Video.id >> Encode.string)


encodeMaybe : (a -> Value) -> Maybe a -> Value
encodeMaybe encodeItem =
    Maybe.map encodeItem >> Maybe.withDefault Encode.null


decoder : List Equipment -> Decoder Unlinked
decoder equipment =
    Decode.map2 Unlinked
        (withoutSkillsDecoder equipment)
        (Decode.field "skills" (Decode.list idDecoder))


withoutSkillsDecoder : List Equipment -> Decoder Exercise
withoutSkillsDecoder equipment =
    Decode.map8 Exercise
        (Decode.field "id" idDecoder)
        (Decode.field "name" nameDecoder)
        (Decode.field "equipment" (Decode.list (known "equipment" equipment)))
        (Decode.field "summary" Decode.string)
        (Decode.field "steps" (Decode.list Decode.string))
        (Decode.succeed [])
        (Decode.field "scalings" (Decode.list Decode.string))
        substitutesDecoder
        |> Decode.map2 (|>) videoDecoder
        |> Decode.map2 (|>) sourcesDecoder
        |> Decode.map2 (|>) zonesDecoder


encodeWorking : (part -> String) -> Working part -> Value
encodeWorking toId { main, lesser } =
    Encode.object
        [ ( "main", Encode.list (toId >> Encode.string) main )
        , ( "lesser", Encode.list (toId >> Encode.string) lesser )
        ]


zonesDecoder : Decoder (Maybe Zones)
zonesDecoder =
    fieldOr Nothing "muscles" (workingDecoder Zones.fromMuscles (oneOf "muscle" muscleId Muscle.all))
        |> Decode.andThen
            (\byMuscle ->
                if byMuscle == Nothing then
                    fieldOr Nothing "zones" (workingDecoder Zones.from (oneOf "zone" zoneId Zones.all))

                else
                    Decode.succeed byMuscle
            )


workingDecoder : (Working part -> Zones) -> Decoder part -> Decoder (Maybe Zones)
workingDecoder toZones partDecoder =
    Decode.map2 Working
        (Decode.field "main" (Decode.list partDecoder))
        (Decode.field "lesser" (Decode.list partDecoder))
        |> Decode.map toZones
        |> Decode.nullable


zoneId : Zone -> String
zoneId zone =
    case zone of
        Thighs ->
            "thighs"

        Hips ->
            "hips"

        LowerLegs ->
            "lowerLegs"

        Push ->
            "push"

        Pull ->
            "pull"

        Core ->
            "core"


muscleId : Muscle -> String
muscleId muscle =
    case muscle of
        Quads ->
            "quads"

        Glutes ->
            "glutes"

        Hamstrings ->
            "hamstrings"

        LowerBack ->
            "lowerBack"

        Calves ->
            "calves"

        Shins ->
            "shins"

        Chest ->
            "chest"

        Shoulders ->
            "shoulders"

        Triceps ->
            "triceps"

        UpperBack ->
            "upperBack"

        Traps ->
            "traps"

        Biceps ->
            "biceps"

        Forearms ->
            "forearms"

        Abs ->
            "abs"

        Obliques ->
            "obliques"


substitutesDecoder : Decoder (List Substitute)
substitutesDecoder =
    Decode.map2 Tuple.pair
        (Decode.field "substitutes" (Decode.list Decode.string))
        (fieldOr Dict.empty "timesAsMuch" (Decode.dict timesAsMuchDecoder))
        |> Decode.andThen
            (\( ids, timesAsMuch ) ->
                case Dict.keys timesAsMuch |> List.filter (\id -> not (List.member id ids)) of
                    [] ->
                        ids
                            |> List.map (\id -> Substitute (Dict.get id timesAsMuch |> Maybe.withDefault 1) (Id.fromString id))
                            |> Decode.succeed

                    others ->
                        Decode.fail ("Not among its substitutes: " ++ String.join ", " others ++ ".")
            )


encodeSources : List Source -> Value
encodeSources =
    Encode.list
        (\{ title, address } ->
            Encode.object
                [ ( "title", Encode.string title )
                , ( "address", Encode.string (Source.href address) )
                ]
        )


sourcesDecoder : Decoder (List Source)
sourcesDecoder =
    fieldOr [] "sources" (Decode.list sourceDecoder)


sourceDecoder : Decoder Source
sourceDecoder =
    Decode.map2 Source
        (Decode.field "title" nameDecoder)
        (Decode.field "address" addressDecoder)


addressDecoder : Decoder Source.Address
addressDecoder =
    Decode.string
        |> Decode.andThen
            (Source.addressFrom >> orFail "Expecting the address of a page, from “https://” on.")


videoDecoder : Decoder (Maybe Video)
videoDecoder =
    fieldOr Nothing "video" (Decode.nullable videoIdDecoder)


videoIdDecoder : Decoder Video
videoIdDecoder =
    Decode.string
        |> Decode.andThen
            (Video.fromId >> orFail "Expecting the id of a video on YouTube: the 11 characters after “v=” in its address.")


orFail : String -> Maybe a -> Decoder a
orFail problem =
    Maybe.map Decode.succeed >> Maybe.withDefault (Decode.fail problem)


timesAsMuchDecoder : Decoder Float
timesAsMuchDecoder =
    Decode.float
        |> Decode.andThen
            (\number ->
                if number >= 0.1 && number <= 10 then
                    Decode.succeed number

                else
                    Decode.fail "Expecting from 0.1 to 10 times as much."
            )


{-| Fails when the field is there but wrong, unlike `Decode.maybe`.
-}
fieldOr : a -> String -> Decoder a -> Decoder a
fieldOr missing field decoderOfField =
    Decode.maybe (Decode.field field Decode.value)
        |> Decode.andThen (Maybe.map (\_ -> Decode.field field decoderOfField) >> Maybe.withDefault (Decode.succeed missing))


{-| `Wiki.Links` looks for names in every text, and would find a shorter one everywhere.
-}
nameDecoder : Decoder String
nameDecoder =
    Decode.string
        |> Decode.andThen
            (\name ->
                if String.length (String.trim name) >= 2 then
                    Decode.succeed name

                else
                    Decode.fail "A name needs at least two letters."
            )


{-| Finds the skills among the known exercises and the others in the list. Leaves
out an exercise when one of them is missing, or needs the exercise itself.
-}
link : List Exercise -> List Unlinked -> List Exercise
link others unlinked =
    linkMore (ById.from others) unlinked []


linkMore : ById Id.Exercise Exercise -> List Unlinked -> List Exercise -> List Exercise
linkMore found waiting linked =
    let
        ready : List Exercise
        ready =
            List.filterMap (linkOne found) waiting
    in
    if List.isEmpty ready then
        linked

    else
        linkMore
            (ById.union (ById.from ready) found)
            (List.filter (linkOne found >> (==) Nothing) waiting)
            (linked ++ ready)


linkOne : ById Id.Exercise Exercise -> Unlinked -> Maybe Exercise
linkOne others { exercise, skills } =
    findAll others skills
        |> Maybe.map (\found -> { exercise | skills = List.map Skill found })


findAll : ById Id.Exercise Exercise -> List ExerciseId -> Maybe (List Exercise)
findAll others =
    List.foldr (\id -> Maybe.map2 (::) (ById.get id others)) (Just [])


encodeEquipment : Equipment -> Value
encodeEquipment { id, name, group } =
    Encode.object
        [ ( "id", encodeId id )
        , ( "name", Encode.string name )
        , ( "group", encodeId group.id )
        ]


equipmentDecoder : List Group -> Decoder Equipment
equipmentDecoder groups =
    Decode.map3 Equipment
        (Decode.field "id" idDecoder)
        (Decode.field "name" nameDecoder)
        (Decode.field "group" (known "group" groups))


{-| The server asks about a new one before it has a position.
-}
groupDecoder : Decoder Group
groupDecoder =
    Decode.map3 Group
        (Decode.field "id" idDecoder)
        (Decode.field "name" nameDecoder)
        (fieldOr 0 "position" Decode.int)


encodeId : Id what -> Value
encodeId =
    Id.toString >> Encode.string


idDecoder : Decoder (Id what)
idDecoder =
    Decode.map Id.fromString Decode.string


encodeNamed : { a | id : Id what, name : String } -> Value
encodeNamed { id, name } =
    Encode.object [ ( "id", encodeId id ), ( "name", Encode.string name ) ]


namedDecoder : Decoder (Named what)
namedDecoder =
    Decode.map2 Named (Decode.field "id" idDecoder) (Decode.field "name" Decode.string)


{-| Saved by its id.
-}
known : String -> List { a | id : Id what } -> Decoder { a | id : Id what }
known what =
    oneOf what (.id >> Id.toString)


oneOf : String -> (a -> String) -> List a -> Decoder a
oneOf what toId items =
    let
        byId : Dict String a
        byId =
            List.foldr (\item -> Dict.insert (toId item) item) Dict.empty items
    in
    Decode.string
        |> Decode.andThen (\id -> Dict.get id byId |> orFail ("There is no " ++ what ++ " “" ++ id ++ "”."))
