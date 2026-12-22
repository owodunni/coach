module Today.Page exposing (Model, Msg(..), init, update, view)

import Exercises.Equipment as Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Route
import Timer.Format as Format
import Today.Day exposing (Day)
import Today.Filter as Filter exposing (Filter, TimeLimit(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Library exposing (Entry, Library)
import Workouts.Workout exposing (Company(..))


type alias Model =
    Filter


type Msg
    = TimeChosen TimeLimit
    | EquipmentToggled Equipment
    | CompanyChosen Company


init : Model
init =
    Filter.init


update : Msg -> Model -> Model
update msg model =
    case msg of
        TimeChosen time ->
            { model | time = time }

        EquipmentToggled item ->
            Filter.toggleEquipment item model

        CompanyChosen company ->
            { model | company = company }


view : Day -> Library -> Model -> Html Msg
view day library model =
    Screen.view "Workout of the day"
        [ viewFilter model
        , case Filter.workoutOfTheDay day model library.workouts of
            Just entry ->
                viewWorkout entry

            Nothing ->
                Screen.message "No workout fits. Allow more time or add equipment."
        ]


viewWorkout : Entry -> Html msg
viewWorkout { id, workout } =
    Html.section [ Attr.class "flex flex-col gap-4 rounded-xl border border-line bg-card p-5" ]
        [ Html.h2 [ Attr.class "text-2xl font-bold" ] [ Html.text workout.name ]
        , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Format.describe workout.format) ]
        , RowList.pairs (List.map (\movement -> ( movement.dose, movement.exercise.name )) workout.movements)
        , Button.link { label = "Start workout", href = Route.toHref (Route.Workout id) }
        ]


viewFilter : Model -> Html Msg
viewFilter model =
    Html.details [ Attr.class "rounded-xl border border-line bg-card px-5" ]
        [ Html.summary [ Attr.class "min-h-12 cursor-pointer py-3" ]
            [ Html.span [ Attr.class "font-semibold" ] [ Html.text "Filters" ]
            , Html.span [ Attr.class "text-ink-soft" ] [ Html.text (" · " ++ summary model) ]
            ]
        , Html.div [ Attr.class "flex flex-col gap-5 pt-2 pb-5" ]
            [ Choice.view
                { title = "Time you have"
                , options =
                    [ Minutes 10, Minutes 20, Minutes 30, AnyTime ]
                        |> List.map (\time -> { label = timeName time, chosen = model.time == time, onPress = TimeChosen time })
                }
            , Choice.view
                { title = "Equipment you have"
                , options =
                    Equipment.all
                        |> List.map (\item -> { label = Equipment.name item, chosen = List.member item model.equipment, onPress = EquipmentToggled item })
                }
            , Choice.view
                { title = "Who is training"
                , options =
                    [ Solo, WithPartner ]
                        |> List.map (\company -> { label = companyName company, chosen = model.company == company, onPress = CompanyChosen company })
                }
            ]
        ]


summary : Model -> String
summary model =
    String.join " · "
        [ timeName model.time
        , case model.equipment of
            [] ->
                "No equipment"

            chosen ->
                Equipment.all
                    |> List.filter (\item -> List.member item chosen)
                    |> List.map Equipment.name
                    |> String.join ", "
        , companyName model.company
        ]


timeName : TimeLimit -> String
timeName time =
    case time of
        AnyTime ->
            "Any time"

        Minutes minutes ->
            String.fromInt minutes ++ " min"


companyName : Company -> String
companyName company =
    case company of
        Solo ->
            "Just me"

        WithPartner ->
            "With a partner"
