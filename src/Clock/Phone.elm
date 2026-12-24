port module Clock.Phone exposing (presses, show)

{-| `Phone.tla` models the order of what goes both ways: change it with this.
-}

import Clock.Notification exposing (Count(..), Notification(..), Press(..), Reading)
import Clock.Sound as Sound
import Clock.Timeline exposing (Cue)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Time


port showOnPhone : Value -> Cmd msg


port pressesOnPhone : (Value -> msg) -> Sub msg


show : Maybe Notification -> Cmd msg
show notification =
    showOnPhone (notification |> Maybe.map encode |> Maybe.withDefault Encode.null)


presses : (Maybe ( Press, Time.Posix ) -> msg) -> Sub msg
presses toMsg =
    pressesOnPhone (Decode.decodeValue decoder >> Result.toMaybe >> toMsg)


encode : Notification -> Value
encode notification =
    case notification of
        Ticking { readings, cues, endsAt } ->
            Encode.object
                [ ( "kind", Encode.string "ticking" )
                , ( "readings", Encode.list encodeReading readings )
                , ( "cues", Encode.list encodeCue cues )
                , ( "endsAt", encodeMoment endsAt )
                ]

        Paused { title, detail } ->
            Encode.object
                [ ( "kind", Encode.string "paused" )
                , ( "title", Encode.string title )
                , ( "detail", Encode.string detail )
                ]


encodeReading : Reading -> Value
encodeReading { from, title, detail, count } =
    let
        ( zero, countsDown ) =
            case count of
                UpFrom moment ->
                    ( moment, False )

                DownTo moment ->
                    ( moment, True )
    in
    Encode.object
        [ ( "from", encodeMoment from )
        , ( "title", Encode.string title )
        , ( "detail", Encode.string detail )
        , ( "zero", encodeMoment zero )
        , ( "countsDown", Encode.bool countsDown )
        ]


encodeCue : ( Time.Posix, Cue ) -> Value
encodeCue ( at, cue ) =
    Encode.object
        [ ( "at", encodeMoment at )
        , ( "cue", Encode.string (Sound.name cue) )
        ]


encodeMoment : Time.Posix -> Value
encodeMoment =
    Time.posixToMillis >> Encode.int


decoder : Decoder ( Press, Time.Posix )
decoder =
    Decode.map2 Tuple.pair
        (Decode.field "press" Decode.string |> Decode.andThen decodePress)
        (Decode.field "at" Decode.int |> Decode.map Time.millisToPosix)


decodePress : String -> Decoder Press
decodePress press =
    case press of
        "pause" ->
            Decode.succeed Pause

        "resume" ->
            Decode.succeed Resume

        _ ->
            Decode.fail ("Unknown press: " ++ press)
