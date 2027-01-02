module Workouts.BlockView exposing (Fold(..), Heading, view, viewInWorkout, viewLabelled)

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
    viewCard [ viewKind (viewKindName links block.kind) block.kind ] (viewWork links { belowFormat = Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links (Format.explain block.prescription.format)), actions = [] } rounds block)


viewInWorkout : Links Route -> { heading : Heading msg, fold : Fold msg, onAnother : Maybe msg, onRemove : Maybe msg, lookBack : Html msg } -> Html msg -> Block -> Html msg
viewInWorkout links { heading, fold, onAnother, onRemove, lookBack } rounds block =
    let
        actions : List (Html msg)
        actions =
            List.filterMap identity
                [ onAnother |> Maybe.map (\another -> Button.icon { label = "Another warm-up", icon = Html.span [ Attr.class "text-ink-soft" ] [ Icon.another ], onPress = another })
                , onRemove |> Maybe.map (\remove -> Button.close { label = "Remove " ++ block.name, onPress = remove })
                ]

        viewWith : Html msg -> Html msg -> List (Html msg) -> List (Html msg) -> Html msg
        viewWith kindName name buttons =
            viewCard
                [ viewKind kindName block.kind
                , Html.div [ Attr.class "min-w-0 flex-1" ] [ name ]
                , Html.span [ Attr.class "shrink-0" ] [ Html.text (Format.timeNeeded (Format.totalSeconds block.prescription.format)) ]
                , viewButtons buttons
                ]

        viewUnfolded : { besideName : List (Html msg), besideFormat : List (Html msg) } -> Html msg
        viewUnfolded { besideName, besideFormat } =
            viewWith (viewKindName links block.kind)
                (viewName heading block)
                besideName
                (viewWork links { belowFormat = lookBack, actions = besideFormat } rounds block)

        foldButton : Bool -> msg -> Html msg
        foldButton isUnfolded onToggle =
            Button.foldCard { label = "What to do in " ++ block.name, isUnfolded = isUnfolded, onToggle = onToggle }
    in
    case fold of
        AlwaysUnfolded ->
            viewUnfolded { besideName = actions, besideFormat = [] }

        Unfolded onToggle ->
            viewUnfolded { besideName = [ foldButton True onToggle ], besideFormat = actions }

        Folded onToggle ->
            viewWith (Html.text (Block.kindName block.kind)) (heading [ Attr.class "truncate text-subsection" ] [ Html.text block.name ]) [ foldButton False onToggle ] []


viewButtons : List (Html msg) -> Html msg
viewButtons buttons =
    Html.div [ Attr.class "-my-2.5 -mr-3 -ml-2 flex min-w-11 shrink-0 justify-end" ] buttons


{-| The name leads to the block, with what goes well with it.
-}
viewName : Heading msg -> Block -> Html msg
viewName heading { id, name } =
    heading [ Attr.class "-my-2.5 text-subsection" ] [ Link.name { name = name, href = Route.toHref (Route.Block id) } ]


viewCard : List (Html msg) -> List (Html msg) -> Html msg
viewCard top work =
    Html.section [ Attr.class "relative flex flex-col gap-1 material-card rounded-card px-4 py-2.5" ]
        (Html.div [ Attr.class "flex min-h-6 items-start gap-2" ] top :: work)


viewWork : Links Route -> { belowFormat : Html msg, actions : List (Html msg) } -> Html msg -> Block -> List (Html msg)
viewWork links { belowFormat, actions } rounds { prescription, goal } =
    [ Html.div [ Attr.class "flex items-center" ]
        [ Html.p [ Attr.class "min-w-0 flex-1 text-ink-soft" ] [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describeRounds prescription.format) ]
        , viewButtons actions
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
