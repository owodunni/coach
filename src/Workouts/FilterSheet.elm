module Workouts.FilterSheet exposing (Effect(..), Model, Msg(..), init, update, viewButton, viewSheet)

import Exercises.Equipment as Equipment exposing (Equipment)
import Html exposing (Html)
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company(..))
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Workout as Workout


{-| There is no filter until the athlete chooses something. That differs from a filter that asks for
nothing special, which still leaves out the workouts that need equipment.
-}
type alias Model =
    { filter : Maybe Filter }


type Msg
    = Opened
    | Closed
    | Cleared
    | TimeChosen TimeLimit
    | EquipmentToggled Equipment
    | CompanyChosen Company


type Effect
    = NoEffect
    | OpenSheet
    | CloseSheet


init : Model
init =
    { filter = Nothing }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        Opened ->
            ( model, OpenSheet )

        Closed ->
            ( model, CloseSheet )

        Cleared ->
            ( { model | filter = Nothing }, NoEffect )

        TimeChosen time ->
            choose (\filter -> { filter | time = time }) model

        EquipmentToggled item ->
            choose (Filter.toggleEquipment item) model

        CompanyChosen company ->
            choose (\filter -> { filter | company = company }) model


choose : (Filter -> Filter) -> Model -> ( Model, Effect )
choose change model =
    ( { model | filter = model.filter |> Maybe.withDefault Filter.init |> change |> Just }, NoEffect )


viewButton : Model -> Html Msg
viewButton { filter } =
    Button.iconWithCount
        { label = "Filters"
        , icon = Icon.filter
        , count = filter |> Maybe.map Filter.choiceCount |> Maybe.withDefault 0
        , onPress = Opened
        }


{-| `whenNotSet` is the filter the screen goes by until the athlete sets one. The list of workouts has
none: it shows everything.
-}
viewSheet : Links Route -> { whenNotSet : Maybe Filter, found : Int } -> Model -> Html Msg
viewSheet links { whenNotSet, found } model =
    Sheet.view
        { title = "Filters"
        , corner =
            if model.filter == Nothing then
                Html.text ""

            else
                Button.quiet { label = "Clear", onPress = Cleared }
        , onClose = Closed
        }
        (viewChoices links
            (if model.filter == Nothing then
                whenNotSet

             else
                model.filter
            )
            ++ [ if found == 0 then
                    Button.disabled "No workout fits"

                 else
                    Button.primary { label = "Show " ++ Workout.countName found, onPress = Closed }
               ]
        )


viewChoices : Links Route -> Maybe Filter -> List (Html Msg)
viewChoices links filter =
    let
        isChosen : (Filter -> Bool) -> Bool
        isChosen has =
            filter |> Maybe.map has |> Maybe.withDefault False
    in
    [ Choice.view
        { title = LinkedText.viewWord links (Word.definition Glossary.filter) "Time you have"
        , options =
            [ Minutes 10, Minutes 20, Minutes 30, AnyTime ]
                |> List.map (\time -> { label = Filter.timeName time, chosen = isChosen (.time >> (==) time), onPress = TimeChosen time })
        }
    , Choice.view
        { title = LinkedText.viewWord links (Word.definition Glossary.equipment) "Equipment you have"
        , options =
            Equipment.all
                |> List.map (\item -> { label = Equipment.name item, chosen = isChosen (.equipment >> List.member item), onPress = EquipmentToggled item })
        }
    , Choice.view
        { title = LinkedText.viewWord links (Word.definition Glossary.company) "Who is training"
        , options =
            [ Solo, WithPartner ]
                |> List.map (\company -> { label = Block.companyName company, chosen = isChosen (.company >> (==) company), onPress = CompanyChosen company })
        }
    ]
