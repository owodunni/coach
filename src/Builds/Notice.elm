module Builds.Notice exposing (Apk(..), Notice(..), apkUrl, decoder)

import Json.Decode as Decode exposing (Decoder)


{-| Something to tell about the build of the app that is running.
-}
type Notice
    = OpeningPreview Int
    | ShowingPreview Int
    | PreviewFailed Int
    | NeedsNewApp Apk
    | UpdateReady Int


type Apk
    = Latest
    | OfPullRequest Int


{-| Where `.github/workflows/android.yml` puts the APKs.
-}
apkUrl : Apk -> String
apkUrl apk =
    "https://github.com/owodunni/coach/releases/download/"
        ++ (case apk of
                Latest ->
                    "main-latest/coach.apk"

                OfPullRequest number ->
                    "previews/coach-pr-" ++ String.fromInt number ++ ".apk"
           )


decoder : Decoder Notice
decoder =
    Decode.map2 Tuple.pair
        (Decode.field "kind" Decode.string)
        (Decode.field "preview" (Decode.nullable Decode.int))
        |> Decode.andThen
            (\notice ->
                case notice of
                    ( "openingPreview", Just number ) ->
                        Decode.succeed (OpeningPreview number)

                    ( "showingPreview", Just number ) ->
                        Decode.succeed (ShowingPreview number)

                    ( "previewFailed", Just number ) ->
                        Decode.succeed (PreviewFailed number)

                    ( "needsNewApp", Just number ) ->
                        Decode.succeed (NeedsNewApp (OfPullRequest number))

                    ( "needsNewApp", Nothing ) ->
                        Decode.succeed (NeedsNewApp Latest)

                    ( "updateReady", Just number ) ->
                        Decode.succeed (UpdateReady number)

                    ( kind, _ ) ->
                        Decode.fail ("Unknown notice: " ++ kind)
            )
