module Today.Page exposing (Avoided, Model, Msg, Today, init, recommended, update, view)

import Date exposing (Date)
import Distinct
import Html exposing (Html)
import Html.Attributes as Attr
import Html.Lazy
import Id exposing (BlockId, WorkoutId)
import Library.Collection as Collection exposing (Collection)
import Route exposing (Route)
import Sentence
import Today.DayName as DayName
import Today.History as History exposing (Day, History)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.BlockResult as BlockResult
import Workouts.EarlierResults as EarlierResults exposing (EarlierResult, EarlierResults)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Set exposing (Possible)
import Workouts.WarmedUp as WarmedUp
import Workouts.Workout as Workout exposing (Workout)
import Workouts.WorkoutView as WorkoutView


type alias Model =
    { skipped : Int }


type Msg
    = AnotherPressed


init : Model
init =
    { skipped = 0 }


update : Msg -> Model -> Model
update msg model =
    case msg of
        AnotherPressed ->
            { model | skipped = model.skipped + 1 }


recommended : { today | recommendations : List Workout, changed : Maybe Workout } -> Model -> Maybe Workout
recommended { recommendations, changed } { skipped } =
    if changed == Nothing then
        WorkoutOfTheDay.choose { skipped = skipped } recommendations

    else
        changed


{-| What `Main` knows about today, and the parts of other pages that it hands over.
-}
type alias Today msg =
    { recommendations : List Workout
    , changed : Maybe Workout
    , filter : Filter
    , possible : Possible
    , avoided : List (Avoided msg)
    , history : History
    , earlier : EarlierResults
    , collection : Collection
    , viewPreference : Workout -> Html msg
    , viewBriefing : Workout -> Html msg
    , viewStart : Workout -> Html msg
    , viewFilters : { isOnlyAction : Bool } -> Html msg
    , toMsg : Msg -> msg
    }


{-| What there is of one kind, with its plural.
-}
type alias Avoided msg =
    { kind : String, names : List String, onShow : msg }


view : Links Route -> Date -> Today msg -> Model -> Html msg
view links date ({ recommendations, changed, filter, possible, history, earlier, collection, viewPreference, viewBriefing, viewStart, viewFilters, toMsg } as today) model =
    let
        title : Html msg
        title =
            LinkedText.viewTitleOf links (Word.definition Glossary.workoutOfTheDay) |> Screen.titleInBar

        days : List (Html msg)
        days =
            if List.isEmpty (daysToShow date history) then
                []

            else
                [ Html.Lazy.lazy4 viewDays date collection earlier history ]
    in
    case recommended today model of
        Nothing ->
            Screen.viewWithActions [ viewFilters { isOnlyAction = True } ] title (viewNothingFits links today ++ days)

        Just workout ->
            Screen.viewWithActions
                [ Html.div [ Attr.class "flex gap-2" ] [ viewFilters { isOnlyAction = False }, Html.div [ Attr.class "grid flex-1" ] [ viewStart workout ] ] ]
                title
                (viewWorkout links
                    { hasOthers = List.any (\{ id } -> id /= workout.id) recommendations
                    , isDone = History.isDoneOn date history workout
                    , onAnother = toMsg AnotherPressed
                    , note = WarmedUp.explainTime { filter = filter, isChanged = changed /= Nothing } workout
                    , possible = possible
                    }
                    workout
                    { preference = viewPreference workout, briefing = viewBriefing workout }
                    :: days
                )


viewNothingFits : Links Route -> Today msg -> List (Html msg)
viewNothingFits links { avoided } =
    if List.isEmpty avoided then
        [ Screen.message (LinkedText.view links Filter.nothingFits) ]

    else
        [ Screen.message (LinkedText.view links "No workout fits. Choose another time or style, add equipment, or avoid less.")
        , RowList.view
            (List.map
                (\{ kind, names, onShow } ->
                    RowList.button { title = kind ++ " you avoid", detail = Sentence.shorten names, action = "Show", for = String.toLower kind ++ " you avoid", onPress = onShow }
                )
                avoided
            )
        ]


viewDays : Date -> Collection -> EarlierResults -> History -> Html msg
viewDays date collection earlier history =
    Html.div [ Attr.class "flex flex-col gap-4" ] (daysToShow date history |> List.map (viewDay date collection earlier))


{-| What you did not do today is no history yet.
-}
daysToShow : Date -> History -> List Day
daysToShow today history =
    ({ date = today, workouts = History.doneOn today history } :: History.before today history)
        |> List.filter (.workouts >> List.isEmpty >> not)


viewDay : Date -> Collection -> EarlierResults -> Day -> Html msg
viewDay today collection earlier { date, workouts } =
    Screen.section (Html.text (DayName.title today date))
        (Html.div [ Attr.class "flex flex-col gap-2" ] (List.map (\{ id, name, isDone } -> Html.Lazy.lazy5 viewEntry collection id name isDone (EarlierResults.ofWorkout date id earlier)) workouts))


viewEntry : Collection -> WorkoutId -> String -> Bool -> List EarlierResult -> Html msg
viewEntry collection id name isDone earlier =
    let
        inWorkout : Maybe Workout
        inWorkout =
            Collection.findWorkout id collection

        blocks : List BlockId
        blocks =
            List.map (.result >> .attempt >> .block >> .id) earlier ++ (inWorkout |> Maybe.map (Workout.mainBlocks >> List.map .id) |> Maybe.withDefault [])

        describe : EarlierResult -> String
        describe { result } =
            if List.length (Distinct.by identity blocks) > 1 then
                result.attempt.block.name ++ ": " ++ BlockResult.describe result

            else
                BlockResult.describe result
    in
    RowList.card
        (case inWorkout of
            Just workout ->
                { title = workout.name, results = List.map describe earlier, detail = Workout.describeWithNeeds workout, isDone = isDone, href = Just (Route.toHref (Route.Workout id)) }

            Nothing ->
                { title = name, results = List.map describe earlier, detail = "Not in the app any more", isDone = isDone, href = Nothing }
        )


viewWorkout : Links Route -> { hasOthers : Bool, isDone : Bool, onAnother : msg, note : Maybe String, possible : Possible } -> Workout -> { preference : Html msg, briefing : Html msg } -> Html msg
viewWorkout links { hasOthers, isDone, onAnother, note, possible } workout { preference, briefing } =
    let
        look : Html.Attribute msg
        look =
            if isDone then
                Attr.class "rounded-card bg-accent-soft p-4"

            else
                Attr.class ""
    in
    Html.div [ Attr.class "flex flex-col gap-2" ]
        [ Html.div [ Attr.class "flex flex-col", look ]
            [ Html.div [ Attr.class "flex items-start justify-between gap-2" ]
                [ Html.h2 [ Attr.class "-my-2.5 min-w-0 text-heading" ] [ Link.name { name = workout.name, href = Route.toHref (Route.Workout workout.id) } ]
                , Html.div [ Attr.class "-mt-2 flex shrink-0 items-center gap-1" ]
                    [ preference
                    , Optional.when hasOthers
                        (Button.secondaryIcon { label = "Another workout", icon = Icon.another, onPress = onAnother })
                    ]
                ]
            , WorkoutView.viewSummary links [ Attr.class "text-ink-soft" ] possible workout
            , Optional.when isDone
                (Html.div [ Attr.class "-ml-1" ] [ RowList.doneTag ])
            ]
        , note |> Optional.view (\text -> Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links text))
        , briefing
        , RowList.adding { title = "Add a block", detail = "Such as a skill or a cool-down", href = Route.toHref Route.Blocks }
        ]
