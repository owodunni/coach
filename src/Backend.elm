port module Backend exposing (greetingAnswered, requestGreeting)

{-| Everything the app asks of Rust, and the answers. `backend.ts` is the
other side of these ports.
-}


port requestGreeting : String -> Cmd msg


{-| Nothing when Rust could not answer.
-}
port greetingAnswered : (Maybe String -> msg) -> Sub msg
