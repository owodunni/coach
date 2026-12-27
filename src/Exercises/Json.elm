module Exercises.Json exposing (Unlinked, decoder, encode, encodeEquipment, encodeMaybe, encodeSources, encodeVideo, equipmentDecoder, fieldOr, link, nameDecoder, oneOf, sourcesDecoder, videoDecoder)

{-| An exercise as it is saved and sent. It names its equipment and skills by
their id, so it needs the known equipment, and is only whole again once the skills are linked.
-}

import Dict exposing (Dict)
import Exercises.Equipment as Equipment exposing (Equipment, Group(..))
import Exercises.Exercise as Exercise exposing (Exercise, Skill(..), Substitute(..))
import Exercises.Muscle as Muscle exposing (Muscle(..))
import Exercises.Source as Source exposing (Source)
import Exercises.Video as Video exposing (Video)
import Exercises.Zones as Zones exposing (Working, Zone(..), Zones)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)


type alias Unlinked =
    { exercise : Exercise
    , skills : List String
    }


{-| Apps from before a substitute could take more or less of it read only the ids.
-}
encode : Exercise -> Value
encode exercise =
    Encode.object
        [ ( "id", Encode.string exercise.id )
        , ( "name", Encode.string exercise.name )
        , ( "equipment", Encode.list (.id >> Encode.string) exercise.equipment )
        , ( "summary", Encode.string exercise.summary )
        , ( "steps", Encode.list Encode.string exercise.steps )
        , ( "skills", Encode.list (.id >> Encode.string) (Exercise.skills exercise) )
        , ( "scalings", Encode.list Encode.string exercise.scalings )
        , ( "substitutes", Encode.list (\(Substitute _ id) -> Encode.string id) exercise.substitutes )
        , ( "timesAsMuch", Encode.object (List.map (\(Substitute timesAsMuch id) -> ( id, Encode.float timesAsMuch )) exercise.substitutes) )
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
        (Decode.field "skills" (Decode.list Decode.string))


withoutSkillsDecoder : List Equipment -> Decoder Exercise
withoutSkillsDecoder equipment =
    Decode.map8 Exercise
        (Decode.field "id" Decode.string)
        (Decode.field "name" nameDecoder)
        (Decode.field "equipment" (Decode.list (oneOf "equipment" .id equipment)))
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
                            |> List.map (\id -> Substitute (Dict.get id timesAsMuch |> Maybe.withDefault 1) id)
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
link known unlinked =
    linkMore (known |> List.map (\exercise -> ( exercise.id, exercise )) |> Dict.fromList) unlinked []


linkMore : Dict String Exercise -> List Unlinked -> List ( String, Exercise ) -> List Exercise
linkMore known waiting linked =
    let
        ready : List ( String, Exercise )
        ready =
            List.filterMap (linkOne known) waiting
    in
    if List.isEmpty ready then
        List.map Tuple.second linked

    else
        linkMore
            (Dict.union (Dict.fromList ready) known)
            (List.filter (linkOne known >> (==) Nothing) waiting)
            (linked ++ ready)


linkOne : Dict String Exercise -> Unlinked -> Maybe ( String, Exercise )
linkOne known { exercise, skills } =
    findAll known skills
        |> Maybe.map (\found -> ( exercise.id, { exercise | skills = List.map Skill found } ))


findAll : Dict String Exercise -> List String -> Maybe (List Exercise)
findAll known =
    List.foldr (\id -> Maybe.map2 (::) (Dict.get id known)) (Just [])


encodeEquipment : Equipment -> Value
encodeEquipment { id, name, group } =
    Encode.object
        [ ( "id", Encode.string id )
        , ( "name", Encode.string name )
        , ( "group", Encode.string (groupId group) )
        ]


equipmentDecoder : Decoder Equipment
equipmentDecoder =
    Decode.map3 Equipment
        (Decode.field "id" Decode.string)
        (Decode.field "name" nameDecoder)
        (Decode.field "group" groupDecoder)


groupId : Group -> String
groupId group =
    case group of
        FreeWeights ->
            "freeWeights"

        BarsAndRings ->
            "barsAndRings"

        Machines ->
            "machines"

        OddObjects ->
            "oddObjects"


groupDecoder : Decoder Group
groupDecoder =
    oneOf "group" groupId Equipment.groups


oneOf : String -> (a -> String) -> List a -> Decoder a
oneOf what toId items =
    let
        byId : Dict String a
        byId =
            List.foldr (\item -> Dict.insert (toId item) item) Dict.empty items
    in
    Decode.string
        |> Decode.andThen (\id -> Dict.get id byId |> orFail ("There is no " ++ what ++ " “" ++ id ++ "”."))
