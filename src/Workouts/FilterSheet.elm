module Workouts.FilterSheet exposing (Effect(..), Model, Msg(..), init, update, viewButton, viewSheet)

import Exercises.Equipment as Equipment exposing (Equipment, Group)
import Html exposing (Html)
import Html.Attributes as Attr
import Route exposing (Route)
import UI.Button as Button
import UI.CheckList as CheckList
import UI.Choice as Choice
import UI.Icon as Icon
import UI.Sheet as Sheet
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Block as Block exposing (Company(..))
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter, TimeLimit(..))
import Workouts.SavedFilter exposing (SavedFilter)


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
            choose (Filter.setEquipment (List.map .id items) isChosen) model

        FavouriteToggled { id } ->
            let
                changed : Model
                changed =
                    { model | favourites = Favourites.toggle id model.favourites }
            in
            if Favourites.has id changed.favourites then
                -- What you like to use, you have. It can still be your favourite when you leave it at home.
                choose (Filter.setEquipment [ id ] True) changed

            else
                save changed

        GroupToggled group ->
            ( { model
                | unfolded =
                    if List.member group model.unfolded then
                        List.filter ((/=) group) model.unfolded

                    else
                        group :: model.unfolded
              }
            , NoEffect
            )

        CompanyChosen company ->
            choose (\filter -> { filter | company = company }) model


choose : (Filter -> Filter) -> Model -> ( Model, Effect )
choose change model =
    save { model | filter = model.filter |> Maybe.withDefault Filter.init |> change |> Just }


save : Model -> ( Model, Effect )
save model =
    ( model, Save { filter = model.filter, favourites = model.favourites } )


viewButton : { isOpen : Bool } -> List Equipment -> Model -> Html Msg
viewButton { isOpen } equipment { filter } =
    Button.opener
        { label = "Filters"
        , icon = Icon.filter
        , count = filter |> Maybe.map (Filter.choiceCount equipment) |> Maybe.withDefault 0
        , isOpen = isOpen
        , onPress =
            if isOpen then
                Closed

            else
                Opened
        }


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
    Html.p [ Attr.class "text-detail text-ink-soft", Attr.attribute "role" "status" ]
        [ Html.text
            (case found of
                0 ->
                    "No workout fits"

                1 ->
                    "1 workout fits"

                _ ->
                    String.fromInt found ++ " workouts fit"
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
    , Choice.viewTitled (LinkedText.viewTitle links (Word.definition Glossary.equipment) "Equipment you have")
        (Html.div [ Attr.class "flex flex-col gap-2" ]
            (Html.p [ Attr.class "text-detail text-ink-soft" ] (LinkedText.view links "Star your favourites, and they come up more often.")
                :: List.map (viewGroup equipment (\{ id } -> isChosen (.equipment >> List.member id)) model) Equipment.groups
            )
        )
    , Choice.view
        { title = LinkedText.viewTitle links (Word.definition Glossary.company) "Who is training"
        , options =
            [ Solo, WithPartner ]
                |> List.map (\company -> { label = Block.companyName company, chosen = isChosen (.company >> (==) company), onPress = CompanyChosen company })
        }
    ]


viewGroup : List Equipment -> (Equipment -> Bool) -> Model -> Group -> Html Msg
viewGroup equipment isChosen { favourites, unfolded } group =
    case List.filter (\item -> item.group == group) equipment of
        [] ->
            Html.text ""

        items ->
            CheckList.view
                { title = Equipment.groupName group
                , isUnfolded = List.member group unfolded
                , onToggle = GroupToggled group
                , onCheckAll = EquipmentChosen items
                }
                (List.map
                    (\item ->
                        { name = item.name
                        , isChecked = isChosen item
                        , onCheck = EquipmentChosen [ item ]
                        , isStarred = Favourites.has item.id favourites
                        , onStar = FavouriteToggled item
                        }
                    )
                    items
                )
