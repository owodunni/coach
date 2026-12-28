module Builds.Notice exposing (Apk(..), Notice(..), apkUrl)

{-| Something to tell about the build of the app that is running.
-}


type Notice
    = OpeningPreview String
    | PreviewFailed String
    | NeedsNewApp Apk
    | UpdateReady String
    | WaitsForRestart


type Apk
    = Latest
    | OfPreview String


{-| Where `.github/workflows/android.yml` puts the APKs.
-}
apkUrl : Apk -> String
apkUrl apk =
    "https://github.com/owodunni/coach/releases/download/"
        ++ (case apk of
                Latest ->
                    "main-latest/coach.apk"

                OfPreview name ->
                    "previews/coach-" ++ name ++ ".apk"
           )
