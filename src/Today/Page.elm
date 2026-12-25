module Today.Page exposing (Model, Msg, init, recommended, update, view)

import Date exposing (Date)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format
import Today.History as History exposing (Day, Entry, History)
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
import Workouts.Attempt as Attempt exposing (Attempt)
import Workouts.Block as Block
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Rounds as Rounds
import Workouts.Workout as Workout exposing (Workout)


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


recommended : Date -> { sheet | filter : Maybe Filter, favourites : Favourites } -> List Workout -> Model -> Maybe Workout
recommended date sheet workouts { skipped } =
    fitting sheet workouts |> NonEmpty.fromList |> Maybe.map (WorkoutOfTheDay.choose date { skipped = skipped })


fitting : { sheet | filter : Maybe Filter, favourites : Favourites } -> List Workout -> List Workout
fitting { filter, favourites } =
    WorkoutOfTheDay.fitting filter >> Favourites.moreOften favourites


view : Links Route -> Date -> { sheet | filter : Maybe Filter, favourites : Favourites } -> { workouts : List Workout, history : History, findWorkout : String -> Maybe Workout, attempts : Workout -> NonEmpty Attempt } -> Model -> Html Msg
view links date sheet { workouts, history, findWorkout, attempts } model =
    let
        title : Html Msg
        title =
            LinkedText.viewWord links (Word.definition Glossary.workoutOfTheDay) "Workout of the day"

        daysBefore : List (Html Msg)
        daysBefore =
            History.before date history |> List.map (viewDay date findWorkout)
    in
    case recommended date sheet workouts model of
        Nothing ->
            Screen.view title (Screen.message (LinkedText.view links Filter.nothingFits) :: daysBefore)

        Just workout ->
            Screen.viewWithActions [ Button.link { label = "Start workout", href = Route.toHref (Route.Workout workout.id) } ]
                title
                (viewWorkout links { hasOthers = List.length (fitting sheet workouts) > 1, isDone = isDoneOn date history workout } workout (attempts workout)
                    :: daysBefore
                )


isDoneOn : Date -> History -> Workout -> Bool
isDoneOn date history { id } =
    History.on date history |> List.any (\entry -> entry.isDone && entry.id == id)


viewDay : Date -> (String -> Maybe Workout) -> Day -> Html msg
viewDay today findWorkout { date, workouts } =
    Screen.section (Html.text (dayName today date))
        (Html.div [ Attr.class "flex flex-col gap-2" ] (List.map (viewEntry findWorkout) workouts))


dayName : Date -> Date -> String
dayName today date =
    if Date.diff Date.Days date today == 1 then
        "Yesterday"

    else if Date.year date == Date.year today then
        Date.format "EEEE d MMMM" date

    else
        Date.format "EEEE d MMMM y" date


viewEntry : (String -> Maybe Workout) -> Entry -> Html msg
viewEntry findWorkout { id, name, isDone } =
    RowList.card
        (case findWorkout id of
            Just workout ->
                { title = workout.name, detail = Workout.describeWithNeeds workout, isDone = isDone, href = Just (Route.toHref (Route.Workout id)) }

            Nothing ->
                { title = name, detail = "Not in the app any more", isDone = isDone, href = Nothing }
        )


viewWorkout : Links Route -> { hasOthers : Bool, isDone : Bool } -> Workout -> NonEmpty Attempt -> Html Msg
viewWorkout links { hasOthers, isDone } workout attempts =
    Screen.card
        [ Html.div [ Attr.class "flex items-start justify-between gap-2" ]
            [ Html.div [ Attr.class "flex min-w-0 flex-col" ]
                [ Html.h2 [ Attr.class "text-heading" ] [ Html.text workout.name ]
                , Html.p [ Attr.class "text-ink-soft" ] (viewDescription links workout)
                , if isDone then
                    RowList.doneTag

                  else
                    Html.text ""
                ]
            , if hasOthers then
                Button.secondaryIcon { label = "Another workout", icon = Icon.another, onPress = AnotherPressed }

              else
                Html.text ""
            ]
        , viewBlocks links workout.id attempts
        ]


viewDescription : Links Route -> Workout -> List (Html msg)
viewDescription links workout =
    case workout.blocks of
        ( { prescription }, [] ) ->
            [ LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format)
            , Html.text (" · " ++ Workout.timeNeeded workout)
            ]

        _ ->
            [ Html.text (Workout.describe workout) ]


viewBlocks : Links Route -> String -> NonEmpty Attempt -> Html msg
viewBlocks links workoutId attempts =
    case attempts of
        ( only, [] ) ->
            viewRounds workoutId 0 only

        several ->
            Html.div [ Attr.class "flex flex-col gap-3" ] (NonEmpty.toList several |> List.indexedMap (viewBlock links workoutId))


viewBlock : Links Route -> String -> Int -> Attempt -> Html msg
viewBlock links workoutId blockNumber ({ block } as attempt) =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-strong" ] [ LinkedText.viewWord links (WordFor.kind block.kind) (Block.kindName block.kind) ]
        , viewRounds workoutId blockNumber attempt
        ]


viewRounds : String -> Int -> Attempt -> Html msg
viewRounds workoutId blockNumber attempt =
    Rounds.viewWith (Rounds.toRows (\{ id } -> Route.WorkoutExercise { workout = workoutId, blockNumber = blockNumber, exercise = id }))
        RowList.amountLinksInCard
        (Attempt.overview attempt)
