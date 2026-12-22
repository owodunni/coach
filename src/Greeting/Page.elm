module Greeting.Page exposing (Effect(..), Greeting, Model, Msg(..), init, update, view)

import Greeting.Name as Name exposing (Name)
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import UI.Button as Button
import UI.TextField as TextField


type alias Model =
    { nameInput : String
    , greeting : Greeting
    }


type Greeting
    = NotRequested
    | Awaiting
    | Received String
    | Unavailable


type Msg
    = NameTyped String
    | Submitted
    | BackendAnswered (Maybe String)


type Effect
    = NoEffect
    | RequestGreeting Name


init : Model
init =
    { nameInput = "", greeting = NotRequested }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        NameTyped input ->
            ( { model | nameInput = input }, NoEffect )

        Submitted ->
            case nameToSubmit model of
                Just name ->
                    ( { model | greeting = Awaiting }, RequestGreeting name )

                Nothing ->
                    ( model, NoEffect )

        BackendAnswered answer ->
            ( { model | greeting = answer |> Maybe.map Received |> Maybe.withDefault Unavailable }, NoEffect )


nameToSubmit : Model -> Maybe Name
nameToSubmit model =
    if model.greeting == Awaiting then
        Nothing

    else
        Name.fromInput model.nameInput


view : Model -> Html Msg
view model =
    Html.main_ [ Attr.class "mx-auto flex max-w-md flex-col gap-6 px-4 py-10" ]
        [ Html.h1 [ Attr.class "text-3xl font-bold" ] [ Html.text "Coach" ]
        , Html.form [ Attr.class "flex flex-col gap-4", Events.onSubmit Submitted ]
            [ TextField.view { id = "name", label = "Your name", value = model.nameInput, onInput = NameTyped }
            , Button.submit { label = "Greet", enabled = nameToSubmit model /= Nothing }
            ]
        , viewGreeting model.greeting
        ]


viewGreeting : Greeting -> Html msg
viewGreeting greeting =
    Html.div [ Attr.attribute "role" "status" ]
        (case greeting of
            NotRequested ->
                []

            Awaiting ->
                [ Html.p [ Attr.class "text-ink-soft" ] [ Html.text "Asking for a greeting…" ] ]

            Received text ->
                [ Html.p [ Attr.class "wrap-anywhere" ] [ Html.text text ] ]

            Unavailable ->
                [ Html.p [ Attr.class "text-problem" ] [ Html.text "No greeting came back. Please try again." ] ]
        )
