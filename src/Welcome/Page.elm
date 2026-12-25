module Welcome.Page exposing (Effect(..), Model, Msg, init, update, view)

{-| What the athlete sees the first time that the app starts: a few steps, side by side, to swipe between.
There are no links to the wiki. A stray tap on one would lead away before the app has begun.
-}

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode exposing (Decoder)
import UI.Button as Button
import UI.Icon as Icon
import Welcome.Drawing as Drawing


{-| The step you see. It follows the scrolling, whether that is a swipe or the button.
-}
type alias Model =
    Step


type Step
    = Introduction
    | Equipment
    | Colours


type Msg
    = Scrolled Step
    | NextPressed Step
    | Finished


type Effect
    = NoEffect
    | Focus String
    | Finish


steps : List Step
steps =
    [ Introduction, Equipment, Colours ]


init : Model
init =
    Introduction


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        Scrolled step ->
            ( step, NoEffect )

        NextPressed step ->
            ( model, Focus (idOf step) )

        Finished ->
            ( model, Finish )


indexOf : Step -> Int
indexOf step =
    steps |> List.indexedMap Tuple.pair |> List.filter (Tuple.second >> (==) step) |> List.head |> Maybe.map Tuple.first |> Maybe.withDefault 0


next : Step -> Maybe Step
next step =
    steps |> List.drop (indexOf step + 1) |> List.head


view : { toMsg : Msg -> msg, equipmentChoices : Html msg, lookChoices : Html msg } -> Model -> Html msg
view { toMsg, equipmentChoices, lookChoices } current =
    Html.main_ [ Attr.class "mx-auto flex h-full w-full max-w-page flex-col" ]
        [ Html.div [ Attr.class "flex min-h-13 items-end justify-end px-2" ]
            [ if next current == Nothing then
                Html.text ""

              else
                Button.quiet { label = "Skip", onPress = toMsg Finished }
            ]
        , Html.div
            [ Attr.class "flex min-h-0 flex-1 overflow-y-hidden swipe-steps"
            , Events.on "scroll" (Decode.map (Scrolled >> toMsg) stepInSight)
            ]
            (List.map (viewStep { equipmentChoices = equipmentChoices, lookChoices = lookChoices }) steps)
        , Html.div [ Attr.class "flex flex-col gap-5 px-4 py-4" ]
            [ viewDots current
            , case next current of
                Just step ->
                    Button.primary { label = "Next", onPress = toMsg (NextPressed step) }

                Nothing ->
                    Button.primary { label = "Show today’s workout", onPress = toMsg Finished }
            ]
        ]


idOf : Step -> String
idOf step =
    "step-" ++ String.fromInt (indexOf step + 1)


stepInSight : Decoder Step
stepInSight =
    Decode.map2 (\scrolled width -> steps |> List.drop (round (scrolled / width)) |> List.head)
        (Decode.at [ "target", "scrollLeft" ] Decode.float)
        (Decode.at [ "target", "clientWidth" ] Decode.float)
        |> Decode.andThen (Maybe.map Decode.succeed >> Maybe.withDefault (Decode.fail "There is no step here."))


viewStep : { equipmentChoices : Html msg, lookChoices : Html msg } -> Step -> Html msg
viewStep { equipmentChoices, lookChoices } step =
    Html.section
        [ Attr.id (idOf step)
        , Attr.tabindex -1
        , Attr.class "flex w-full shrink-0 flex-col gap-8 overflow-y-auto px-4 pt-2 pb-4"
        ]
        (case step of
            Introduction ->
                [ viewTitle Html.h1 "Welcome to Coach" "A CrossFit box at home"
                , Drawing.view
                , Html.ul [ Attr.class "flex shrink-0 flex-col gap-4" ]
                    [ viewPoint Icon.calendar "A workout for every day"
                    , viewPoint Icon.clipboard "Every exercise explained"
                    , viewPoint Icon.stopwatch "A clock you can follow by ear"
                    ]
                ]

            Equipment ->
                [ viewTitle Html.h2 "Your equipment" "You get workouts that you can do with it"
                , equipmentChoices
                ]

            Colours ->
                [ viewTitle Html.h2 "Your colours" "Change them any time in the settings"
                , lookChoices
                ]
        )


viewTitle : (List (Html.Attribute msg) -> List (Html msg) -> Html msg) -> String -> String -> Html msg
viewTitle heading title detail =
    Html.div [ Attr.class "flex flex-col gap-1 text-center" ]
        [ heading [ Attr.class "text-heading" ] [ Html.text title ]
        , Html.p [ Attr.class "text-ink-soft" ] [ Html.text detail ]
        ]


viewPoint : Html msg -> String -> Html msg
viewPoint icon text =
    Html.li [ Attr.class "flex items-center gap-4 text-lead" ]
        [ Html.span [ Attr.class "flex size-12 shrink-0 items-center justify-center rounded-card bg-accent-soft text-accent" ] [ icon ]
        , Html.text text
        ]


viewDots : Step -> Html msg
viewDots current =
    Html.div [ Attr.class "flex justify-center gap-2", Attr.attribute "role" "status" ]
        (Html.span [ Attr.class "sr-only" ]
            [ Html.text ("Step " ++ String.fromInt (indexOf current + 1) ++ " of " ++ String.fromInt (List.length steps)) ]
            :: List.map
                (\step ->
                    Html.span
                        [ Attr.class "h-2 rounded-dot"
                        , Attr.class
                            (if step == current then
                                "w-5 bg-accent"

                             else
                                "w-2 bg-handle"
                            )
                        ]
                        []
                )
                steps
        )
