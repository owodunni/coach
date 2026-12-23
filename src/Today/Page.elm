module Today.Page exposing (Model, Msg(..), init, update, view)

import Date exposing (Date)
import Exercises.Equipment as Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route
import Today.Filter as Filter exposing (Filter, TimeLimit(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.RowList as RowList
import UI.Screen as Screen
import Workouts.Block as Block exposing (Block)
import Workouts.Prescription as Prescription exposing (Overview(..), Row)
import Workouts.Workout as Workout exposing (Company(..), Workout)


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


view : Date -> List Workout -> Model -> Html Msg
view date workouts model =
    Screen.view "Workout of the day"
        [ viewFilter model
        , case Filter.workoutOfTheDay date model workouts of
            Just workout ->
                viewWorkout workout

            Nothing ->
                Screen.message "No workout fits. Allow more time or add equipment."
        ]


viewWorkout : Workout -> Html msg
viewWorkout workout =
    Screen.card
        [ Html.h2 [ Attr.class "text-2xl font-bold" ] [ Html.text workout.name ]
        , Html.p [ Attr.class "text-ink-soft" ] [ Html.text (Workout.describe workout) ]
        , Html.div [ Attr.class "flex flex-col gap-4" ] (Workout.blocks workout |> NonEmpty.toList |> List.map viewBlock)
        , Button.link { label = "Start workout", href = Route.toHref (Route.Workout workout.id) }
        ]


viewBlock : Block -> Html msg
viewBlock { kind, prescription } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-semibold" ] [ Html.text (Block.kindName kind) ]
        , case Prescription.overview prescription of
            EveryRound rows ->
                viewRows rows

            RoundByRound rounds ->
                Html.div [ Attr.class "flex flex-col gap-2" ] (NonEmpty.toList rounds |> List.indexedMap viewNumberedRound)
        ]


viewNumberedRound : Int -> List Row -> Html msg
viewNumberedRound index rows =
    Html.div []
        [ Html.p [ Attr.class "text-ink-soft" ] [ Html.text ("Round " ++ String.fromInt (index + 1)) ]
        , viewRows rows
        ]


viewRows : List Row -> Html msg
viewRows =
    List.map (\{ amount, name } -> ( amount, name )) >> RowList.amounts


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
