module Backend.LibraryJson exposing (decoder)

{-| Reads what the `library` command in Rust answers.
-}

import Exercises.Equipment exposing (Equipment(..))
import Exercises.Exercise exposing (Exercise)
import Json.Decode as Decode exposing (Decoder)
import Timer.Format exposing (Format(..))
import Workouts.Library exposing (Entry, Library)
import Workouts.Workout exposing (Company(..), Movement, Workout)


decoder : Decoder Library
decoder =
    Decode.field "exercises" (Decode.list exerciseDecoder)
        |> Decode.andThen
            (\exercises ->
                Decode.field "workouts" (Decode.list (entryDecoder exercises))
                    |> Decode.map (Library exercises)
            )


exerciseDecoder : Decoder Exercise
exerciseDecoder =
    Decode.map6 Exercise
        (Decode.field "id" Decode.string)
        (Decode.field "name" Decode.string)
        (Decode.field "aliases" (Decode.list Decode.string))
        (Decode.field "equipment" (Decode.list equipmentDecoder))
        (Decode.field "summary" Decode.string)
        (Decode.field "steps" (Decode.list Decode.string))


equipmentDecoder : Decoder Equipment
equipmentDecoder =
    oneOfNames
        [ ( "barbell", Barbell )
        , ( "box", Box )
        , ( "dumbbells", Dumbbells )
        , ( "jumpRope", JumpRope )
        , ( "kettlebell", Kettlebell )
        , ( "pullUpBar", PullUpBar )
        ]


entryDecoder : List Exercise -> Decoder Entry
entryDecoder exercises =
    Decode.map2 Entry
        (Decode.field "id" Decode.string)
        (Decode.map4 Workout
            (Decode.field "name" Decode.string)
            (Decode.field "company" (oneOfNames [ ( "solo", Solo ), ( "partner", WithPartner ) ]))
            (Decode.field "format" formatDecoder)
            (Decode.field "movements" (Decode.list (movementDecoder exercises)))
        )


movementDecoder : List Exercise -> Decoder Movement
movementDecoder exercises =
    Decode.map2 Movement
        (Decode.field "dose" Decode.string)
        (Decode.field "exercise" (oneOfNames (List.map (\exercise -> ( exercise.id, exercise )) exercises)))


formatDecoder : Decoder Format
formatDecoder =
    Decode.field "type"
        (oneOfNames
            [ ( "forTime"
              , Decode.map2 (\rounds capSeconds -> ForTime { rounds = rounds, capSeconds = capSeconds })
                    (positive "rounds")
                    (positive "capSeconds")
              )
            , ( "amrap", Decode.map (\seconds -> Amrap { seconds = seconds }) (positive "seconds") )
            , ( "emom", Decode.map (\rounds -> Emom { rounds = rounds }) (positive "rounds") )
            , ( "intervals"
              , Decode.map3
                    (\rounds workSeconds restSeconds ->
                        Intervals { rounds = rounds, workSeconds = workSeconds, restSeconds = restSeconds }
                    )
                    (positive "rounds")
                    (positive "workSeconds")
                    (positive "restSeconds")
              )
            ]
        )
        |> Decode.andThen identity


positive : String -> Decoder Int
positive field =
    Decode.field field Decode.int
        |> Decode.andThen
            (\number ->
                if number >= 1 then
                    Decode.succeed number

                else
                    Decode.fail (field ++ " must be at least 1")
            )


oneOfNames : List ( String, a ) -> Decoder a
oneOfNames options =
    Decode.string
        |> Decode.andThen
            (\name ->
                case options |> List.filter (\( option, _ ) -> option == name) |> List.head of
                    Just ( _, value ) ->
                        Decode.succeed value

                    Nothing ->
                        Decode.fail ("Unknown name: " ++ name)
            )
