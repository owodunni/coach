module Workouts.FilterSheet exposing (Effect(..), Model, Msg(..), init, update, viewButton, viewButtonInRow, viewSheet)

import Distinct
import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.CheckList as CheckList
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Screen as Screen
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company(..))
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter, Setting(..))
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
    | TimeChosen (Maybe Int)
    | EquipmentChosen Equipment Bool
    | FavouriteToggled Equipment
    | GroupToggled Group
    | CompanyChosen Company
    | StyleToggled Style


type Effect
    = NoEffect
    | OpenSheet
    | CloseSheet
    | Save SavedFilter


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

        TimeChosen time ->
            if time == (Filter.evenWhenOff model.setting).time then
                -- "Any" is already chosen when the filter is off, and would turn it on.
                ( model, NoEffect )

            else
                choose (\filter -> { filter | time = time }) model

        EquipmentChosen item isChosen ->
            choose (Equipment.choose [ item ] isChosen) model

        FavouriteToggled item ->
            let
                changed : Model
                changed =
                    { model | favourites = Favourites.toggle item.id model.favourites }
            in
            if Favourites.has item.id changed.favourites then
                -- What you like to use, you have. It can still be your favourite when you leave it at home.
                choose (Equipment.choose [ item ] True) changed

            else
                save changed

        GroupToggled group ->
            ( { model | unfolded = Distinct.toggle group model.unfolded }, NoEffect )

        CompanyChosen company ->
            choose (\filter -> { filter | company = company }) model

        StyleToggled style ->
            choose (Filter.toggleStyle style) model


choose : (Filter -> Filter) -> Model -> ( Model, Effect )
choose change model =
    save { model | setting = Filter.evenWhenOff model.setting |> change |> On }


save : Model -> ( Model, Effect )
save model =
    ( model, Save { setting = model.setting, favourites = model.favourites } )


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
            , chosen = Filter.whenOn setting |> Maybe.andThen .time |> Maybe.map Filter.timeName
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
            if filter == goesBy (Filter.turnOff model.setting) then
                Html.text ""

            else
                Button.quiet { label = "Clear", onPress = Cleared }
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
        time : Maybe Int
        time =
            Maybe.andThen .time filter

        styles : List Style
        styles =
            filter |> Maybe.map .styles |> Maybe.withDefault []

        owned : List Equipment
        owned =
            Filter.chosenEquipment equipment (Filter.evenWhenOff model.setting)
    in
    [ Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.filter) "Minutes you have"
        , meaning = Filter.workoutLengths time
        , options =
            (Nothing :: List.map Just [ 10, 20, 30, 45, 60 ])
                |> List.map
                    (\minutes ->
                        { label = minutes |> Maybe.map String.fromInt |> Maybe.withDefault "Any"
                        , chosen = minutes == time
                        , onPress = TimeChosen minutes
                        }
                    )
        }
    , Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.company) "Who is training"
        , meaning = ""
        , options =
            [ Solo, WithPartner ]
                |> List.map (\company -> { label = Block.companyName company, chosen = Maybe.map .company filter == Just company, onPress = CompanyChosen company })
        }
    , Choice.viewSeveral
        { title = LinkedText.viewTitle links (Word.definition Glossary.style) "Style"
        , meaning = chosenName "Any style" (List.length styles)
        , options =
            Style.all
                |> List.map (\style -> { label = Style.name style, chosen = List.member style styles, onPress = StyleToggled style })
        }
    , Choice.viewTitled
        { title = LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment you have"
        , meaning = chosenName "No equipment" (List.length owned)
        }
        (Html.div [ Attr.class "flex flex-col gap-2" ]
            [ CheckList.viewTogether (List.map (viewGroup owned model) (Equipment.byGroup equipment))
            , Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Star your favourites, and they come up more often.")
            ]
        )
    ]


chosenName : String -> Int -> String
chosenName none count =
    if count == 0 then
        none

    else
        String.fromInt count ++ " chosen"


viewGroup : List Equipment -> Model -> ( Group, List Equipment ) -> CheckList.Group Msg
viewGroup owned { favourites, unfolded } ( group, items ) =
    { title = group.name
    , isUnfolded = List.member group unfolded
    , onToggle = GroupToggled group
    , rows =
        List.map
            (\item ->
                { name = item.name
                , isChecked = List.member item owned
                , onCheck = EquipmentChosen item
                , star = Just { isStarred = Favourites.has item.id favourites, onStar = FavouriteToggled item }
                }
            )
            items
    }
