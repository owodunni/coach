module Builds.Running exposing (Build, Running, commitUrl, decoder)

import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Time


{-| Without an APK, Coach runs in a browser.
-}
type alias Running =
    { webApp : Build
    , apk : Maybe Build
    }


type alias Build =
    { commit : String
    , date : Date
    , nativeCommit : String
    , preview : Maybe String
    }


commitUrl : String -> String
commitUrl commit =
    "https://github.com/owodunni/coach/commit/" ++ commit


decoder : Decoder Running
decoder =
    Decode.map2 Running
        (Decode.field "webApp" build)
        (Decode.field "apk" (Decode.nullable build))


build : Decoder Build
build =
    Decode.map4 Build
        (Decode.field "commit" Decode.string)
        (Decode.field "builtAt" Decode.int |> Decode.map (\seconds -> Date.fromPosix Time.utc (Time.millisToPosix (seconds * 1000))))
        (Decode.field "nativeCommit" Decode.string)
        (Decode.field "preview" (Decode.nullable Decode.string))
