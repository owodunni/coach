module Main exposing (main)

import Backend
import Browser
import Greeting.Name as Name
import Greeting.Page as Greeting


main : Program () Greeting.Model Greeting.Msg
main =
    Browser.element
        { init = \() -> ( Greeting.init, Cmd.none )
        , update = \msg model -> Greeting.update msg model |> Tuple.mapSecond perform
        , view = Greeting.view
        , subscriptions = \_ -> Backend.greetingAnswered Greeting.BackendAnswered
        }


perform : Greeting.Effect -> Cmd msg
perform effect =
    case effect of
        Greeting.NoEffect ->
            Cmd.none

        Greeting.RequestGreeting name ->
            Backend.requestGreeting (Name.toString name)
