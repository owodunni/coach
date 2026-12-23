module Builds.Notice exposing (Apk(..), Notice(..), apkUrl, decoder)

import Json.Decode as Decode exposing (Decoder)


{-| Something to tell about the build of the app that is running.
-}
type Notice
    = OpeningPreview String
    | ShowingPreview String
    | PreviewFailed String
    | NeedsNewApp Apk
    | UpdateReady String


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


decoder : Decoder Notice
decoder =
    Decode.map2 Tuple.pair
        (Decode.field "kind" Decode.string)
        (Decode.field "preview" (Decode.nullable Decode.string))
        |> Decode.andThen
            (\notice ->
                case notice of
                    ( "openingPreview", Just name ) ->
                        Decode.succeed (OpeningPreview name)

                    ( "showingPreview", Just name ) ->
                        Decode.succeed (ShowingPreview name)

                    ( "previewFailed", Just name ) ->
                        Decode.succeed (PreviewFailed name)

                    ( "needsNewApp", Just name ) ->
                        Decode.succeed (NeedsNewApp (OfPreview name))

                    ( "needsNewApp", Nothing ) ->
                        Decode.succeed (NeedsNewApp Latest)

                    ( "updateReady", Just name ) ->
                        Decode.succeed (UpdateReady name)

                    ( kind, _ ) ->
                        Decode.fail ("Unknown notice: " ++ kind)
            )
