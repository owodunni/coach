module Exercises.Json exposing (Unlinked, decoder, encode, link, nameDecoder)

{-| An exercise as it is saved and sent. It names its skills and substitutes by their id, so it
is only whole again once they are linked.
-}

import Dict exposing (Dict)
import Exercises.Equipment as Equipment exposing (Equipment(..))
import Exercises.Exercise as Exercise exposing (Exercise, Skill(..), Substitute(..))
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)


type alias Unlinked =
    { id : String
    , name : String
    , equipment : List Equipment
    , summary : String
    , steps : List String
    , skills : List String
    , scalings : List String
    , substitutes : List String
    }


encode : Exercise -> Value
encode exercise =
    Encode.object
        [ ( "id", Encode.string exercise.id )
        , ( "name", Encode.string exercise.name )
        , ( "equipment", Encode.list (equipmentId >> Encode.string) exercise.equipment )
        , ( "summary", Encode.string exercise.summary )
        , ( "steps", Encode.list Encode.string exercise.steps )
        , ( "skills", Encode.list (.id >> Encode.string) (Exercise.skills exercise) )
        , ( "scalings", Encode.list Encode.string exercise.scalings )
        , ( "substitutes", Encode.list (.id >> Encode.string) (Exercise.substitutes exercise) )
        ]


decoder : Decoder Unlinked
decoder =
    Decode.map8 Unlinked
        (Decode.field "id" Decode.string)
        (Decode.field "name" nameDecoder)
        (Decode.field "equipment" (Decode.list equipmentDecoder))
        (Decode.field "summary" Decode.string)
        (Decode.field "steps" (Decode.list Decode.string))
        (Decode.field "skills" (Decode.list Decode.string))
        (Decode.field "scalings" (Decode.list Decode.string))
        (Decode.field "substitutes" (Decode.list Decode.string))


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


{-| Finds the skills and substitutes among the known exercises and the others in the list. Leaves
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
            (List.filter (\{ id } -> List.all (Tuple.first >> (/=) id) ready) waiting)
            (linked ++ ready)


linkOne : Dict String Exercise -> Unlinked -> Maybe ( String, Exercise )
linkOne known { id, name, equipment, summary, steps, skills, scalings, substitutes } =
    Maybe.map2
        (\foundSkills foundSubstitutes ->
            ( id
            , { id = id
              , name = name
              , equipment = equipment
              , summary = summary
              , steps = steps
              , skills = List.map Skill foundSkills
              , scalings = scalings
              , substitutes = List.map Substitute foundSubstitutes
              }
            )
        )
        (findAll known skills)
        (findAll known substitutes)


findAll : Dict String Exercise -> List String -> Maybe (List Exercise)
findAll known =
    List.foldr (\id -> Maybe.map2 (::) (Dict.get id known)) (Just [])


equipmentId : Equipment -> String
equipmentId equipment =
    case equipment of
        Barbell ->
            "barbell"

        Box ->
            "plyo-box"

        Dumbbells ->
            "dumbbells"

        JumpRope ->
            "jump-rope"

        Kettlebell ->
            "kettlebell"

        PullUpBar ->
            "pull-up-bar"


equipmentDecoder : Decoder Equipment
equipmentDecoder =
    Decode.string
        |> Decode.andThen
            (\id ->
                Equipment.all
                    |> List.filter (\equipment -> equipmentId equipment == id)
                    |> List.head
                    |> Maybe.map Decode.succeed
                    |> Maybe.withDefault (Decode.fail ("There is no equipment “" ++ id ++ "”."))
            )
