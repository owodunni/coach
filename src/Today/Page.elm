module Today.Page exposing (Model, Msg(..), init, update, view)

import Date exposing (Date)
import Exercises.Equipment as Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Timer.Format as Format
import Today.Filter as Filter exposing (Filter, TimeLimit(..))
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Link as Link
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Wiki.WordFor as WordFor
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


view : Links Route -> Date -> List Workout -> Model -> Html Msg
view links date workouts model =
    Screen.viewWithIcons
        [ Link.icon { label = "Wiki", icon = Icon.book, href = Route.toHref Route.Wiki }
        , Link.icon { label = "Settings", icon = Icon.gear, href = Route.toHref Route.Settings }
        ]
        (LinkedText.viewWord links (Word.definition Glossary.workoutOfTheDay) "Workout of the day")
        [ viewFilter links model
        , case Filter.workoutOfTheDay date model workouts of
            Just workout ->
                viewWorkout links workout

            Nothing ->
                Screen.message (LinkedText.view links "No workout fits. Allow more time or add equipment.")
        ]


viewWorkout : Links Route -> Workout -> Html msg
viewWorkout links workout =
    Screen.card
        [ Html.h2 [ Attr.class "text-2xl font-bold" ] [ Html.text workout.name ]
        , Html.p [ Attr.class "text-ink-soft" ] [ viewDescription links workout ]
        , Html.div [ Attr.class "flex flex-col gap-4" ] (Workout.blocks workout |> NonEmpty.toList |> List.map (viewBlock links))
        , Button.link { label = "Start workout", href = Route.toHref (Route.Workout workout.id) }
        ]


viewDescription : Links Route -> Workout -> Html msg
viewDescription links workout =
    case Workout.blocks workout of
        ( { prescription }, [] ) ->
            LinkedText.viewWord links (WordFor.format prescription.format) (Format.describe prescription.format)

        _ ->
            Html.text (Workout.describe workout)


viewBlock : Links Route -> Block -> Html msg
viewBlock links { kind, prescription } =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "font-semibold" ] [ LinkedText.viewWord links (WordFor.kind kind) (Block.kindName kind) ]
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


viewFilter : Links Route -> Model -> Html Msg
viewFilter links model =
    Html.details [ Attr.class "rounded-xl border border-line bg-card px-5" ]
        [ Html.summary [ Attr.class "min-h-12 cursor-pointer py-3" ]
            [ Html.span [ Attr.class "font-semibold" ] [ Html.text "Filters" ]
            , Html.span [ Attr.class "text-ink-soft" ] [ Html.text (" · " ++ summary model) ]
            ]
        , Html.div [ Attr.class "flex flex-col gap-5 pt-2 pb-5" ]
            [ Choice.view
                { title = LinkedText.viewWord links (Word.definition Glossary.filter) "Time you have"
                , options =
                    [ Minutes 10, Minutes 20, Minutes 30, AnyTime ]
                        |> List.map (\time -> { label = timeName time, chosen = model.time == time, onPress = TimeChosen time })
                }
            , Choice.view
                { title = LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment you have"
                , options =
                    Equipment.all
                        |> List.map (\item -> { label = Equipment.name item, chosen = List.member item model.equipment, onPress = EquipmentToggled item })
                }
            , Choice.view
                { title = LinkedText.viewWord links (Word.definition Glossary.company) "Who is training"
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
