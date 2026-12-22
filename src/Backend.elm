port module Backend exposing (libraryAnswered, playCue, requestLibrary)

{-| Everything the app asks of the world outside Elm. `backend.ts` answers for
Rust and `sound.ts` plays the cues.
-}

import Json.Decode as Decode


port requestLibrary : () -> Cmd msg


{-| Null when Rust could not answer.
-}
port libraryAnswered : (Decode.Value -> msg) -> Sub msg


port playCue : String -> Cmd msg
