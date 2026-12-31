module Workouts.BlockView exposing (Heading, view, viewInWorkout, viewLabelled)

import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Timer.Format as Format
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block, Kind(..))
import Workouts.Prescription as Prescription


{-| Html.h2 or Html.h3, for the place of the blocks on the screen.
-}
type alias Heading msg =
    List (Html.Attribute msg) -> List (Html msg) -> Html msg


{-| On a screen that already has its name and its time.
-}
view : Links Route -> Html msg -> Block -> Html msg
view links =
    viewCard links { besideKind = [], name = Html.text "", lookBack = Html.text "" }


viewInWorkout : Links Route -> { heading : Heading msg, onAnother : Maybe msg, onRemove : Maybe msg, lookBack : Html msg } -> Html msg -> Block -> Html msg
viewInWorkout links { heading, onAnother, onRemove, lookBack } rounds block =
    viewCard links
        { besideKind =
            [ Html.span [ Attr.class "ml-auto font-strong" ] [ Html.text (Format.timeNeeded (Format.totalSeconds block.prescription.format)) ]
            , Html.div [ Attr.class "-my-2.5 -mr-3 flex" ]
                (List.filterMap identity
                    [ onAnother |> Maybe.map (\another -> Button.icon { label = "Another warm-up", icon = Html.span [ Attr.class "text-ink-soft" ] [ Icon.another ], onPress = another })
                    , onRemove |> Maybe.map (\remove -> Button.close { label = "Remove " ++ block.name, onPress = remove })
                    ]
                )
            ]
        , name = viewName heading block
        , lookBack = lookBack
        }
        rounds
        block


{-| The name leads to the block, with what goes well with it.
-}
viewName : Heading msg -> Block -> Html msg
viewName heading { id, name } =
    heading [ Attr.class "-my-1.5 text-subsection" ] [ Link.name { name = name, href = Route.toHref (Route.Block id) } ]


viewCard : Links Route -> { besideKind : List (Html msg), name : Html msg, lookBack : Html msg } -> Html msg -> Block -> Html msg
viewCard links { besideKind, name, lookBack } rounds { kind, prescription, goal } =
    Html.section [ Attr.class "flex flex-col gap-1 material-card rounded-card p-4" ]
        [ Html.div [ Attr.class "flex min-h-6 items-center gap-2" ] (viewKind links kind :: besideKind)
        , name
        , Html.div [ Attr.class "flex flex-col" ]
            [ Html.p [ Attr.class "text-ink-soft" ] [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describeRounds prescription.format) ]
            , Html.p [ Attr.class "mt-2 text-detail text-ink-soft" ] (LinkedText.view links (Format.explain prescription.format))
            , goal |> Optional.view (viewLabelled links (Word.definition Glossary.goal) "Goal")
            , lookBack
            ]
        , rounds
        , Optional.when (Prescription.startsOver prescription)
            (Html.p [ Attr.class "text-detail text-ink-soft" ] [ Html.text "Then start over." ])
        ]


viewKind : Links Route -> Kind -> Html msg
viewKind links kind =
    Html.span
        [ Attr.class "shrink-0 rounded-badge px-2 py-0.5 text-kind"
        , Attr.class
            (case kind of
                WarmUp ->
                    "bg-warm-up text-on-warm-up"

                CoolDown ->
                    "bg-warm-up text-on-warm-up"

                SkillBlock ->
                    "bg-accent-soft text-accent"

                Main _ ->
                    "bg-accent text-on-accent"
            )
        ]
        [ LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind) ]


{-| A line below the format, such as the goal.
-}
viewLabelled : Links Route -> Word.Definition -> String -> String -> Html msg
viewLabelled links definition label text =
    Html.p [ Attr.class "text-detail" ]
        (Html.span [ Attr.class "font-strong" ] [ LinkedText.viewTitle links definition label ]
            :: LinkedText.view links (": " ++ text)
        )
