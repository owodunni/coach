module Workouts.BlockView exposing (Fold(..), Heading, view, viewInWorkout, viewLabelled)

import Html exposing (Html)
import Html.Attributes as Attr
import Html.Events as Events
import Json.Decode as Decode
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
import Workouts.Block as Block exposing (Block, Kind(..), MainKind(..))
import Workouts.Prescription as Prescription


{-| Html.h2 or Html.h3, for the place of the blocks on the screen.
-}
type alias Heading msg =
    List (Html.Attribute msg) -> List (Html msg) -> Html msg


type Fold msg
    = AlwaysUnfolded
    | Unfolded msg
    | Folded msg


{-| On a screen that already has its name and its time.
-}
view : Links Route -> Html msg -> Block -> Html msg
view links rounds block =
    viewCard [ viewKind (viewKindName links block.kind) block.kind ] (viewWork links { belowFormat = Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links (Format.explain block.prescription.format)), button = Nothing } rounds block)


viewInWorkout : Links Route -> { heading : Heading msg, fold : Fold msg, onAnother : Maybe msg, onRemove : Maybe msg, lookBack : Html msg } -> Html msg -> Block -> Html msg
viewInWorkout links { heading, fold, onAnother, onRemove, lookBack } rounds block =
    let
        viewTop : Html msg -> Html msg -> Maybe (Html msg) -> List (Html msg)
        viewTop kindName name button =
            [ viewKind kindName block.kind
            , Html.div [ Attr.class "min-w-0 flex-1" ] [ name ]
            , Html.span [ Attr.class "shrink-0" ] [ Html.text (Format.timeNeeded (Format.totalSeconds block.prescription.format)) ]
            , viewButton button
            , viewRemove (onRemove |> Maybe.map (\remove -> Button.close { label = "Remove " ++ block.name, onPress = remove }))
            ]

        viewUnfolded : Maybe (Html msg) -> Html msg
        viewUnfolded button =
            viewCard (viewTop (viewKindName links block.kind) (viewName heading block) button)
                (viewWork links
                    { belowFormat = lookBack
                    , button = onAnother |> Maybe.map (\another -> Button.icon { label = "Another warm-up", icon = Html.span [ Attr.class "text-ink-soft" ] [ Icon.another ], onPress = another })
                    }
                    rounds
                    block
                )

        foldButton : Bool -> msg -> Html msg
        foldButton isUnfolded onToggle =
            Button.foldCard { label = "What to do in " ++ block.name, isUnfolded = isUnfolded, onToggle = onToggle }
    in
    swipeAway onRemove
        (case fold of
            AlwaysUnfolded ->
                viewUnfolded Nothing

            Unfolded onToggle ->
                viewUnfolded (Just (foldButton True onToggle))

            Folded onToggle ->
                viewCard
                    (viewTop (Html.text (Block.kindName block.kind))
                        (heading [ Attr.class "truncate text-subsection" ] [ Html.text block.name ])
                        (Just (foldButton False onToggle))
                    )
                    []
        )


swipeAway : Maybe msg -> Html msg -> Html msg
swipeAway onRemove card =
    case onRemove of
        Just remove ->
            Html.node "swipe-away" [ Attr.class "block", Events.on "swipedaway" (Decode.succeed remove) ] [ card ]

        Nothing ->
            card


{-| Its place stays empty without one, so that the time is in the same place on every card.
-}
viewButton : Maybe (Html msg) -> Html msg
viewButton button =
    Html.div [ Attr.class "-my-2.5 -mr-3 -ml-2 min-w-11 shrink-0" ] [ Optional.view identity button ]


{-| For a mouse, a keyboard and a screen reader, which cannot swipe.
-}
viewRemove : Maybe (Html msg) -> Html msg
viewRemove button =
    Html.div [ Attr.class "sr-only focus-within:not-sr-only wide:not-sr-only" ]
        [ Html.div [ Attr.class "relative -my-2.5 -mr-3 ml-1 min-w-11" ] [ Optional.view identity button ] ]


{-| The name leads to the block, with what goes well with it.
-}
viewName : Heading msg -> Block -> Html msg
viewName heading { id, name } =
    heading [ Attr.class "-my-2.5 text-subsection" ] [ Link.name { name = name, href = Route.toHref (Route.Block id) } ]


viewCard : List (Html msg) -> List (Html msg) -> Html msg
viewCard top work =
    Html.section [ Attr.class "relative flex flex-col gap-1 material-card rounded-card px-4 py-2.5" ]
        (Html.div [ Attr.class "flex min-h-6 items-start gap-2" ] top :: work)


viewWork : Links Route -> { belowFormat : Html msg, button : Maybe (Html msg) } -> Html msg -> Block -> List (Html msg)
viewWork links { belowFormat, button } rounds { prescription, goal } =
    [ Html.div [ Attr.class "flex items-center" ]
        [ Html.p [ Attr.class "min-w-0 flex-1 text-ink-soft" ] [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describeRounds prescription.format) ]
        , viewButton button
        ]
    , goal |> Optional.view (viewLabelled links (Word.definition Glossary.goal) "Goal")
    , belowFormat
    , rounds
    , Optional.when (Prescription.startsOver prescription)
        (Html.p [ Attr.class "text-detail text-ink-soft" ] [ Html.text "Then start over." ])
    ]


viewKindName : Links Route -> Kind -> Html msg
viewKindName links kind =
    LinkedText.viewTitle links (WordFor.kind kind) (Block.kindName kind)


viewKind : Html msg -> Kind -> Html msg
viewKind name kind =
    Html.span
        [ Attr.class "shrink-0 rounded-badge px-2 py-0.5 text-kind"
        , Attr.class
            (case kind of
                WarmUp ->
                    "bg-warm-up text-on-warm-up"

                SkillBlock ->
                    "bg-skill text-on-kind"

                Main Strength ->
                    "bg-strength text-on-kind"

                Main Metcon ->
                    "bg-metcon text-on-kind"

                Main Flow ->
                    "bg-flow text-on-kind"

                CoolDown ->
                    "bg-cool-down text-on-kind"
            )
        ]
        [ name ]


{-| A line below the format, such as the goal.
-}
viewLabelled : Links Route -> Word.Definition -> String -> String -> Html msg
viewLabelled links definition label text =
    Html.p [ Attr.class "text-detail" ]
        (Html.span [ Attr.class "font-strong" ] [ LinkedText.viewTitle links definition label ]
            :: LinkedText.view links (": " ++ text)
        )
