module Workouts.FilterSheet exposing (Effect(..), Model, Msg(..), init, update, viewButton, viewButtonInRow, viewEquipment, viewSheet, viewTimes)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Exercises.EquipmentView as EquipmentView
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.CheckList as CheckList
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Optional as Optional
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company, Kind)
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter, Setting(..), Time)
import Workouts.SavedFilter exposing (SavedFilter)
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout


type alias Model =
    { setting : Setting
    , favourites : Favourites
    , unfolded : List Group
    }


type Msg
    = Opened
    | Closed
    | Cleared
    | TimeToggled Time
    | EquipmentChosen (List Equipment) Bool
    | FavouriteToggled Equipment
    | GroupToggled Group
    | CompanyChosen Company
    | StyleToggled Style
    | KindToggled Kind


type Effect
    = NoEffect
    | OpenSheet
    | CloseSheet
    | Save SavedFilter
    | SaveNewFavourite Equipment SavedFilter


init : Maybe SavedFilter -> Model
init saved =
    { setting = saved |> Maybe.map .setting |> Maybe.withDefault (Off { equipment = [] })
    , favourites = saved |> Maybe.map .favourites |> Maybe.withDefault Favourites.none
    , unfolded = []
    }


update : Msg -> Model -> ( Model, Effect )
update msg model =
    case msg of
        Opened ->
            ( model, OpenSheet )

        Closed ->
            ( model, CloseSheet )

        Cleared ->
            save { model | setting = Filter.turnOff model.setting }

        TimeToggled time ->
            choose (Filter.toggleTime time) model

        EquipmentChosen items isChosen ->
            choose (Equipment.choose items isChosen) model

        FavouriteToggled item ->
            let
                changed : Model
                changed =
                    { model | favourites = Favourites.toggle item.id model.favourites }
            in
            if Favourites.has item.id changed.favourites then
                -- What you like to use, you have. It can still be your favourite when you leave it at home.
                choose (Equipment.choose [ item ] True) changed
                    |> (\( starred, _ ) -> ( starred, SaveNewFavourite item (toSave starred) ))

            else
                save changed

        GroupToggled group ->
            ( { model | unfolded = Distinct.toggle group model.unfolded }, NoEffect )

        CompanyChosen company ->
            choose (\filter -> { filter | company = company }) model

        StyleToggled style ->
            choose (Filter.toggleStyle style) model

        KindToggled kind ->
            choose (Filter.toggleKind kind) model


choose : (Filter -> Filter) -> Model -> ( Model, Effect )
choose change model =
    save { model | setting = Filter.evenWhenOff model.setting |> change |> On }


save : Model -> ( Model, Effect )
save model =
    ( model, Save (toSave model) )


toSave : Model -> SavedFilter
toSave { setting, favourites } =
    { setting = setting, favourites = favourites }


{-| Shows your time, as that is what changes from day to day. It is wide when changing the filter is all there is to do.
-}
viewButton : { isOpen : Bool, isOnlyAction : Bool } -> Model -> Html Msg
viewButton { isOpen, isOnlyAction } { setting } =
    if isOnlyAction && not isOpen then
        Button.primary { label = "Filters", onPress = Opened }

    else
        Button.openerWithText
            { label = "Filters"
            , icon = Icon.filter
            , chosen = Filter.whenOn setting |> Maybe.andThen (.times >> Filter.timesInShort)
            , isOpen = isOpen
            , onOpen = Opened
            , onClose = Closed
            }


viewButtonInRow : { isOpen : Bool } -> List Equipment -> Model -> Html Msg
viewButtonInRow { isOpen } equipment { setting } =
    Button.openerInRow
        { label = "Filters"
        , icon = Icon.filter
        , count = Filter.whenOn setting |> Maybe.map (Filter.choiceCount equipment) |> Maybe.withDefault 0
        , isOpen = isOpen
        , onOpen = Opened
        , onClose = Closed
        }


viewSheet : Sheet.Place -> Links Route -> { goesBy : Setting -> Maybe Filter, equipment : List Equipment, found : Int, show : Int -> String } -> Model -> Html Msg
viewSheet place links { goesBy, equipment, found, show } model =
    let
        filter : Maybe Filter
        filter =
            goesBy model.setting

        choices : List (Html Msg)
        choices =
            viewChoices links equipment filter model
    in
    Sheet.view place
        { title = "Filters"
        , corner =
            Optional.unless (filter == goesBy (Filter.turnOff model.setting))
                (Button.quiet { label = "Clear", onPress = Cleared })
        , action =
            if found == 0 then
                Button.disabled "No workout fits"

            else
                Button.primary { label = show found, onPress = Closed }
        , onClose = Closed
        }
        (case place of
            Sheet.OverScreen ->
                choices

            Sheet.InSidePanel ->
                viewFound found :: choices
        )


viewFound : Int -> Html msg
viewFound found =
    Screen.message
        [ Html.text
            (Workout.countName found
                ++ (if found == 1 then
                        " fits"

                    else
                        " fit"
                   )
            )
        ]


viewChoices : Links Route -> List Equipment -> Maybe Filter -> Model -> List (Html Msg)
viewChoices links equipment filter model =
    let
        styles : List Style
        styles =
            filter |> Maybe.map .styles |> Maybe.withDefault []
    in
    [ viewTimes links (filter |> Maybe.map .times |> Maybe.withDefault [])
    , Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.company) "Who is training"
        , options =
            Block.allCompanies
                |> List.map (\company -> { label = Block.companyName company, chosen = Maybe.map .company filter == Just company, onPress = CompanyChosen company })
        }
    , Choice.view
        { title = LinkedText.viewTitleOf links (Word.definition Glossary.style)
        , options =
            Style.all
                |> List.map (\style -> { label = Style.name style, chosen = List.member style styles, onPress = StyleToggled style })
        }
    , Choice.viewApart
        { title = LinkedText.viewTitle links (Word.definition Glossary.mainBlock) "Besides the main blocks"
        , options =
            Filter.offeredKinds
                |> List.map (\kind -> { label = Block.kindName kind, chosen = Filter.allows (Maybe.withDefault Filter.init filter) kind, onPress = KindToggled kind })
        }
    , Choice.viewTitled
        (LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment you have")
        (viewEquipment links equipment model)
    ]


viewTimes : Links Route -> List Time -> Html Msg
viewTimes links times =
    Choice.viewExplained
        { title = LinkedText.viewTitle links (Word.definition Glossary.filter) "Minutes you have"
        , meaning = Filter.lengths times |> Maybe.withDefault "Any length"
        , options =
            Filter.allTimes
                |> List.map (\option -> { label = Filter.timeLabel option, chosen = List.member option times, onPress = TimeToggled option })
        }


viewEquipment : Links Route -> List Equipment -> Model -> Html Msg
viewEquipment links equipment model =
    let
        owned : List Equipment
        owned =
            Filter.chosenEquipment equipment (Filter.evenWhenOff model.setting)
    in
    Html.div [ Attr.class "flex flex-col gap-2" ]
        [ equipment
            |> EquipmentView.checkListGroups
                { unfolded = model.unfolded
                , isChecked = \item -> List.member item owned
                , star = \item -> Just { isStarred = Favourites.has item.id model.favourites, onStar = FavouriteToggled item }
                , onToggle = GroupToggled
                , onCheck = EquipmentChosen
                }
            |> CheckList.view
        , Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Star your favourites, and they come up more often.")
        ]
