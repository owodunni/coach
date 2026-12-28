module Workouts.FilterSheet exposing (Effect(..), Model, Msg(..), init, update, viewButton, viewButtonInRow, viewSheet, viewWideButton)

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
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.SavedFilter exposing (SavedFilter)
import Workouts.Style as Style exposing (Style)
import Workouts.Workout as Workout


{-| There is no filter until the athlete chooses something. That differs from a filter that asks for
nothing special, which still leaves out the workouts that need equipment.
-}
type alias Model =
    { filter : Maybe Filter
    , favourites : Favourites
    , unfolded : List Group
    }


type Msg
    = Opened
    | Closed
    | Cleared
    | TimeToggled TimeLimit
    | EquipmentChosen (List Equipment) Bool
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
    { filter = saved |> Maybe.andThen .filter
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
            save { model | filter = Nothing }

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
    save { model | filter = model.filter |> Maybe.withDefault Filter.init |> change |> Just }


save : Model -> ( Model, Effect )
save model =
    ( model, Save { filter = model.filter, favourites = model.favourites } )


{-| Shows your time, as that is what changes from day to day.
-}
viewButton : { isOpen : Bool } -> Model -> Html Msg
viewButton { isOpen } { filter } =
    Button.openerWithText
        { label = "Filters"
        , icon = Icon.filter
        , chosen = filter |> Maybe.andThen .time |> Maybe.map Filter.timeName
        , isOpen = isOpen
        , onPress = toggled isOpen
        }


{-| For when changing the filter is all there is to do.
-}
viewWideButton : { isOpen : Bool } -> Model -> Html Msg
viewWideButton { isOpen } model =
    if isOpen then
        viewButton { isOpen = isOpen } model

    else
        Button.primary { label = "Filters", onPress = Opened }


viewButtonInRow : { isOpen : Bool } -> List Equipment -> Model -> Html Msg
viewButtonInRow { isOpen } equipment { filter } =
    Button.openerInRow
        { label = "Filters"
        , icon = Icon.filter
        , count = filter |> Maybe.map (Filter.choiceCount equipment) |> Maybe.withDefault 0
        , isOpen = isOpen
        , onPress = toggled isOpen
        }


toggled : Bool -> Msg
toggled isOpen =
    if isOpen then
        Closed

    else
        Opened


{-| `whenNotSet` is the filter the screen goes by until the athlete sets one. The list of workouts has
none: it shows everything.
-}
viewSheet : Sheet.Place -> Links Route -> { whenNotSet : Maybe Filter, equipment : List Equipment, found : Int, show : Int -> String } -> Model -> Html Msg
viewSheet place links { whenNotSet, equipment, found, show } model =
    let
        choices : List (Html Msg)
        choices =
            viewChoices links
                equipment
                (if model.filter == Nothing then
                    whenNotSet

                 else
                    model.filter
                )
                model
    in
    Sheet.view place
        { title = "Filters"
        , corner =
            if model.filter == Nothing then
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
        isChosen : (Filter -> Bool) -> Bool
        isChosen has =
            filter |> Maybe.map has |> Maybe.withDefault False
    in
    [ Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.filter) "Time you have"
        , options =
            [ Minutes 10, Minutes 20, Minutes 30, MinutesOrMore 45 ]
                |> List.map (\time -> { label = Filter.timeName time, chosen = isChosen (.time >> (==) (Just time)), onPress = TimeToggled time })
        }
    , Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.style) "Style"
        , options =
            Style.all
                |> List.map (\style -> { label = Style.name style, chosen = isChosen (.styles >> List.member style), onPress = StyleToggled style })
        }
    , Choice.viewTitled (LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment you have")
        (Html.div [ Attr.class "flex flex-col gap-2" ]
            (Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Star your favourites, and they come up more often.")
                :: List.map (viewGroup (\{ id } -> isChosen (.equipment >> List.member id)) model) (Equipment.byGroup equipment)
            )
        )
    , Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.company) "Who is training"
        , options =
            [ Solo, WithPartner ]
                |> List.map (\company -> { label = Block.companyName company, chosen = isChosen (.company >> (==) company), onPress = CompanyChosen company })
        }
    ]


viewGroup : (Equipment -> Bool) -> Model -> ( Group, List Equipment ) -> Html Msg
viewGroup isChosen { favourites, unfolded } ( group, items ) =
    CheckList.view
        { title = group.name
        , isUnfolded = List.member group unfolded
        , onToggle = GroupToggled group
        , onCheckAll = EquipmentChosen items
        }
        (List.map
            (\item ->
                { name = item.name
                , isChecked = isChosen item
                , onCheck = EquipmentChosen [ item ]
                , star = Just { isStarred = Favourites.has item.id favourites, onStar = FavouriteToggled item }
                }
            )
            items
        )
