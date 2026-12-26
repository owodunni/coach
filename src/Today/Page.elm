module Today.Page exposing (Model, Msg, init, recommended, update, view)

import Date exposing (Date)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import Today.History as History exposing (Day, Entry, History)
import Today.Steering as Steering exposing (Trained)
import Today.WorkoutOfTheDay as WorkoutOfTheDay
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter)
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


{-| The one that you changed today, or else the one that is chosen.
-}
recommended : Date -> Maybe Trained -> { sheet | filter : Maybe Filter, favourites : Favourites } -> { today | workouts : List Workout, changed : Maybe Workout } -> Model -> Maybe Workout
recommended date trained sheet { workouts, changed } model =
    if changed == Nothing then
        chosen date trained sheet workouts model

    else
        changed


chosen : Date -> Maybe Trained -> { sheet | filter : Maybe Filter, favourites : Favourites } -> List Workout -> Model -> Maybe Workout
chosen date trained { filter, favourites } workouts { skipped } =
    WorkoutOfTheDay.fitting filter workouts
        |> WorkoutOfTheDay.spread
        |> Steering.betterHalf trained
        |> Tuple.mapBoth (Favourites.moreOften favourites) (Favourites.moreOften favourites)
        |> WorkoutOfTheDay.choose date { skipped = skipped }


view : Links Route -> Date -> { sheet | filter : Maybe Filter, favourites : Favourites } -> { workouts : List Workout, changed : Maybe Workout, trained : Maybe Trained, history : History, findWorkout : String -> Maybe Workout, viewBriefing : Workout -> List (Html msg), viewStart : Workout -> Html msg, toMsg : Msg -> msg } -> Model -> Html msg
view links date sheet ({ workouts, trained, history, findWorkout, viewBriefing, viewStart, toMsg } as today) model =
    let
        title : Html msg
        title =
            LinkedText.viewTitle links (Word.definition Glossary.workoutOfTheDay) "Workout of the day"

        daysBefore : List (Html msg)
        daysBefore =
            History.before date history |> List.map (viewDay date findWorkout)
    in
    case recommended date trained sheet today model of
        Nothing ->
            Screen.view title (Screen.message (LinkedText.view links Filter.nothingFits) :: daysBefore)

        Just workout ->
            Screen.viewWithActions [ viewStart workout ]
                title
                (viewWorkout links { hasOthers = WorkoutOfTheDay.fitting sheet.filter workouts |> List.any (\{ id } -> id /= workout.id), isDone = isDoneOn date history workout, onAnother = toMsg AnotherPressed } workout (viewBriefing workout)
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


viewWorkout : Links Route -> { hasOthers : Bool, isDone : Bool, onAnother : msg } -> Workout -> List (Html msg) -> Html msg
viewWorkout links { hasOthers, isDone, onAnother } workout briefing =
    Screen.card
        (Html.div [ Attr.class "flex items-start justify-between gap-2" ]
            [ Html.div [ Attr.class "flex min-w-0 flex-col" ]
                [ Html.h2 [ Attr.class "-my-2.5 text-heading" ] [ Link.name { name = workout.name, href = Route.toHref (Route.Workout workout.id) } ]
                , Html.div [ Attr.class "text-ink-soft" ]
                    [ Html.p [] (WorkoutView.viewTimeAndNeeds links workout)
                    , WorkoutView.viewOriginal links workout
                    ]
                , if isDone then
                    RowList.doneTag

                  else
                    Html.text ""
                ]
            , Html.div [ Attr.class "flex gap-2" ]
                [ Button.secondaryIconLink { label = "Edit workout", icon = Icon.edit, href = Route.toHref (Route.EditWorkout workout.id) }
                , if hasOthers then
                    Button.secondaryIcon { label = "Another workout", icon = Icon.another, onPress = onAnother }

                  else
                    Html.text ""
                ]
            ]
            :: briefing
        )
