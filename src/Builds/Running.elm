module Builds.Running exposing (Build, Preview, Running, Told, ToldBuild, commitUrl, from, pullRequestUrl)

import Date exposing (Date)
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


{-| As the shell knows it, with times in seconds since 1970.
-}
type alias Told =
    { webApp : ToldBuild
    , apk : Maybe ToldBuild
    , preview : Maybe Preview
    , otherPreviews : List String
    }


type alias ToldBuild =
    { commit : String, builtAt : Int, nativeCommit : String }


commitUrl : String -> String
commitUrl commit =
    "https://github.com/owodunni/coach/commit/" ++ commit


{-| GitHub finds the pull request of a branch.
-}
pullRequestUrl : Preview -> String
pullRequestUrl { branch } =
    "https://github.com/owodunni/coach/pull/" ++ Url.percentEncode branch


from : Told -> Running
from { webApp, apk, preview, otherPreviews } =
    { webApp = toBuild webApp, apk = Maybe.map toBuild apk, preview = preview, otherPreviews = otherPreviews }


toBuild : ToldBuild -> Build
toBuild { commit, builtAt, nativeCommit } =
    { commit = commit, date = Date.fromPosix Time.utc (Time.millisToPosix (builtAt * 1000)), nativeCommit = nativeCommit }
