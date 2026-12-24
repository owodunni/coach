module Workouts.FilterSheet exposing (Model, Msg(..), close, init, update, view)

import Exercises.Equipment as Equipment exposing (Equipment)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.Workout as Workout exposing (Company(..))


{-| There is no filter until the athlete chooses something. That differs from a filter that asks for
nothing special, which still leaves out the workouts that need equipment.
-}
type alias Model =
    { filter : Maybe Filter
    , isOpen : Bool
    }


type Msg
    = Opened
    | Closed
    | Cleared
    | TimeChosen TimeLimit
    | EquipmentToggled Equipment
    | CompanyChosen Company


init : Model
init =
    { filter = Nothing, isOpen = False }


update : Msg -> Model -> Model
update msg model =
    case msg of
        Opened ->
            { model | isOpen = True }

        Closed ->
            close model

        Cleared ->
            { model | filter = Nothing }

        TimeChosen time ->
            choose (\filter -> { filter | time = time }) model

        EquipmentToggled item ->
            choose (Filter.toggleEquipment item) model

        CompanyChosen company ->
            choose (\filter -> { filter | company = company }) model


close : Model -> Model
close model =
    { model | isOpen = False }


choose : (Filter -> Filter) -> Model -> Model
choose change model =
    { model | filter = model.filter |> Maybe.withDefault Filter.init |> change |> Just }


{-| The button that floats over the end of a screen, and the sheet it opens. The screen says which
filter it goes by when none is set, if any, how many workouts it finds, and whether it ends in a row
of actions to stay clear of.
-}
view : Links Route -> { whenNotSet : Maybe Filter, found : Int, hasActions : Bool } -> Model -> Html Msg
view links { whenNotSet, found, hasActions } model =
    Html.div [ Attr.attribute "role" "search", Attr.class "relative mx-auto h-0 w-full max-w-page" ]
        [ Html.div
            [ Attr.class "absolute right-4"
            , Attr.class
                (if hasActions then
                    "bottom-20"

                 else
                    "bottom-4"
                )
            ]
            [ Button.floating
                { label = "Filters"
                , icon = Icon.filter
                , count = model.filter |> Maybe.map Filter.choiceCount |> Maybe.withDefault 0
                , onPress = Opened
                }
            ]
        , if model.isOpen then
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

          else
            Html.text ""
        ]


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
                |> List.map (\company -> { label = Filter.companyName company, chosen = isChosen (.company >> (==) company), onPress = CompanyChosen company })
        }
    ]
