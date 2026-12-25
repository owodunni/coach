module Today.DateJson exposing (decoder, encode)

import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)


encode : Date -> Value
encode =
    Date.toIsoString >> Encode.string


decoder : Decoder Date
decoder =
    Decode.string
        |> Decode.andThen
            (\text ->
                case Date.fromIsoString text of
                    Ok date ->
                        Decode.succeed date

                    Err error ->
                        Decode.fail error
            )
