module Builds.Running exposing (Build, Preview, Running, commitUrl, decoder, pullRequestUrl)

import Date exposing (Date)
import Json.Decode as Decode exposing (Decoder)
import Time
import Url


{-| Without an APK, Coach runs in a browser.
-}
type alias Running =
    { webApp : Build
    , apk : Maybe Build
    , preview : Maybe Preview
    , otherPreviews : List String
    }


type alias Build =
    { commit : String
    , date : Date
    , nativeCommit : String
    }


type alias Preview =
    { name : String
    , branch : String
    , canBeLeft : Bool
    }


commitUrl : String -> String
commitUrl commit =
    "https://github.com/owodunni/coach/commit/" ++ commit


{-| GitHub finds the pull request of a branch.
-}
pullRequestUrl : Preview -> String
pullRequestUrl { branch } =
    "https://github.com/owodunni/coach/pull/" ++ Url.percentEncode branch


decoder : Decoder Running
decoder =
    Decode.map4 Running
        (Decode.field "webApp" build)
        (Decode.field "apk" (Decode.nullable build))
        (Decode.field "preview" (Decode.nullable preview))
        (Decode.field "otherPreviews" (Decode.list Decode.string))


preview : Decoder Preview
preview =
    Decode.map3 Preview
        (Decode.field "name" Decode.string)
        (Decode.field "branch" Decode.string)
        (Decode.field "canBeLeft" Decode.bool)


build : Decoder Build
build =
    Decode.map3 Build
        (Decode.field "commit" Decode.string)
        (Decode.field "builtAt" Decode.int |> Decode.map (\seconds -> Date.fromPosix Time.utc (Time.millisToPosix (seconds * 1000))))
        (Decode.field "nativeCommit" Decode.string)
