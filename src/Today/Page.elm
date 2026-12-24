module Today.Page exposing (Model, Msg, init, update, view)

import Date exposing (Date)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
import Workouts.Block as Block exposing (Block)
import Workouts.Composer as Composer
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Rounds as Rounds
import Workouts.Workout as Workout exposing (Workout)


type alias Model =
    { skipped : Int
    , composed : Maybe Workout
    }


type Msg
    = AnotherPressed
    | Composed Workout
    | ComposedLeft


init : Model
init =
    { skipped = 0, composed = Nothing }


update : Msg -> Model -> Model
update msg model =
    case msg of
        AnotherPressed ->
            { model | skipped = model.skipped + 1 }

        Composed workout ->
            { model | composed = Just workout }

        ComposedLeft ->
            { model | composed = Nothing }


view : Links Route -> Date -> { sheet | filter : Maybe Filter, favourites : Favourites } -> { workouts : List Workout, blocks : List Block } -> Model -> Html Msg
view links date { filter, favourites } { workouts, blocks } model =
    let
        composed : List Workout
        composed =
            Composer.compose (Date.toRataDie date) (Maybe.withDefault Filter.init filter) blocks
                |> Favourites.first favourites
    in
    case model.composed of
        Just workout ->
            viewWithStart workout
                (LinkedText.viewWord links (Word.definition Glossary.composedWorkout) "Composed for you")
                [ viewWorkout links
                    (Composer.after workout.id composed |> Maybe.map (\next -> { label = "Compose another", onPress = Composed next }))
                    workout
                , Button.secondary { label = "Back to the workout of the day", onPress = ComposedLeft }
                ]

        Nothing ->
            viewWorkoutOfTheDay links
                (WorkoutOfTheDay.fitting filter workouts |> Favourites.moreOften favourites |> NonEmpty.fromList |> Maybe.map (\fitting -> ( fitting, WorkoutOfTheDay.choose date { skipped = model.skipped } fitting )))
                (List.head composed)


viewWorkoutOfTheDay : Links Route -> Maybe ( NonEmpty Workout, Workout ) -> Maybe Workout -> Html Msg
viewWorkoutOfTheDay links chosen composed =
    let
        title : Html Msg
        title =
            LinkedText.viewWord links (Word.definition Glossary.workoutOfTheDay) "Workout of the day"

        compose : Html Msg
        compose =
            composed
                |> Maybe.map (\workout -> Button.secondary { label = "Compose a new workout", onPress = Composed workout })
                |> Maybe.withDefault (Html.text "")
    in
    case chosen of
        Nothing ->
            Screen.view title [ Screen.message (LinkedText.view links Filter.nothingFits), compose ]

        Just ( ( _, others ), workout ) ->
            viewWithStart workout
                title
                [ viewWorkout links
                    (if List.isEmpty others then
                        Nothing

                     else
                        Just { label = "Another workout", onPress = AnotherPressed }
                    )
                    workout
                , compose
                ]


viewWithStart : Workout -> Html msg -> List (Html msg) -> Html msg
viewWithStart { id } =
    Screen.viewWithActions [ Button.link { label = "Start workout", href = Route.toHref (Route.Workout id) } ]


viewWorkout : Links Route -> Maybe { label : String, onPress : msg } -> Workout -> Html msg
viewWorkout links another workout =
    Screen.card
        [ Html.div [ Attr.class "flex items-start justify-between gap-2" ]
            [ Html.div [ Attr.class "flex min-w-0 flex-col" ]
                [ Html.h2 [ Attr.class "text-heading" ] [ Html.text workout.name ]
                , Html.p [ Attr.class "text-ink-soft" ] [ viewDescription links workout ]
                ]
            , another
                |> Maybe.map (\{ label, onPress } -> Button.secondaryIcon { label = label, icon = Icon.another, onPress = onPress })
                |> Maybe.withDefault (Html.text "")
            ]
        , viewBlocks links workout.blocks
        ]


viewDescription : Links Route -> Workout -> Html msg
viewDescription links workout =
    case workout.blocks of
        ( { prescription }, [] ) ->
            LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format)

        _ ->
            Html.text (Workout.describe workout)


viewBlocks : Links Route -> NonEmpty Block -> Html msg
viewBlocks links blocks =
    case blocks of
        ( only, [] ) ->
            Rounds.view RowList.amountLinksInCard only.prescription

        several ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList several |> List.map (viewBlock links))


viewBlock : Links Route -> Block -> Html msg
viewBlock links { kind, prescription } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-strong" ] [ LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind) ]
        , Rounds.view RowList.amountLinksInCard prescription
        ]
