module Blocks.PrescriptionField exposing (view)

{-| Changes a prescription. Every change leads from one that can be run to another.
-}

import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty exposing (NonEmpty)
import Route exposing (Route)
import Timer.Format as Format exposing (Format(..))
import Timer.FormatField as FormatField
import UI.Button as Button
import UI.Select as Select
import UI.TextField as TextField
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Workouts.Prescription as Prescription exposing (Prescription, Round)
import Workouts.Set as Set exposing (Amounts, Load(..), Set, Target(..))


view : Links Route -> List Exercise -> (Prescription -> msg) -> Prescription -> Html msg
view links exercises onChange prescription =
    let
        change : Prescription -> msg
        change changed =
            onChange { changed | format = Format.withAtLeast (NonEmpty.length changed.rounds) changed.format }

        changeFormat : Format -> msg
        changeFormat format =
            change { prescription | format = format }

        isOnlyRound : Bool
        isOnlyRound =
            NonEmpty.length prescription.rounds == 1
    in
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (FormatField.view links changeFormat prescription.format
            ++ (NonEmpty.toList prescription.rounds
                    |> List.indexedMap
                        (\index round ->
                            viewRound exercises
                                { title =
                                    if isOnlyRound then
                                        "Every round"

                                    else
                                        "Round " ++ String.fromInt (index + 1)
                                , onChange = \changed -> change { prescription | rounds = NonEmpty.updateAt index changed prescription.rounds }
                                , onRemove = NonEmpty.removeAt index prescription.rounds |> Maybe.map (\rounds -> change { prescription | rounds = rounds })
                                }
                                round
                        )
               )
            ++ [ viewSetsInTurn links prescription
               , if NonEmpty.length prescription.rounds >= Format.highestRoundCount then
                    Html.text ""

                 else
                    viewAdd
                        { label = "Add a different round"
                        , onPress = change { prescription | rounds = NonEmpty.add (NonEmpty.getCycling (NonEmpty.length prescription.rounds - 1) prescription.rounds) prescription.rounds }
                        }
               ]
        )


viewSetsInTurn : Links Route -> Prescription -> Html msg
viewSetsInTurn links prescription =
    let
        explanation : String -> Html msg
        explanation text =
            Html.p [ Attr.class "text-ink-soft" ] (LinkedText.view links text)
    in
    case prescription.format of
        Intervals { workSeconds } ->
            if Prescription.takesSetsInTurn prescription then
                explanation "The clock tells you when to go to the next set."

            else if NonEmpty.toList prescription.rounds |> List.any (\round -> NonEmpty.length round > 1) then
                explanation ("Want the clock to tell you when to go to the next set? Give every set a time as its target, together " ++ Format.clockTime workSeconds ++ ".")

            else
                Html.text ""

        _ ->
            Html.text ""


viewRound : List Exercise -> { title : String, onChange : Round -> msg, onRemove : Maybe msg } -> Round -> Html msg
viewRound exercises { title, onChange, onRemove } round =
    viewGroup (Attr.class "separated material-card rounded-card px-4")
        { title = title, onRemove = onRemove }
        ((NonEmpty.toList round
            |> List.indexedMap
                (\index set ->
                    viewSet exercises
                        { title = "Set " ++ String.fromInt (index + 1)
                        , onChange = \changed -> onChange (NonEmpty.updateAt index changed round)
                        , onRemove = NonEmpty.removeAt index round |> Maybe.map onChange
                        }
                        set
                )
         )
            ++ [ Html.div [ Attr.class "py-1" ] [ viewAdd { label = "Add a set", onPress = onChange (NonEmpty.add (NonEmpty.getCycling (NonEmpty.length round - 1) round) round) } ] ]
        )


viewAdd : { label : String, onPress : msg } -> Html msg
viewAdd options =
    Html.div [ Attr.class "-ml-2" ] [ Button.quiet options ]


viewSet : List Exercise -> { title : String, onChange : Set -> msg, onRemove : Maybe msg } -> Set -> Html msg
viewSet exercises { title, onChange, onRemove } set =
    viewGroup (Attr.class "gap-4 pt-1 pb-4")
        { title = title, onRemove = onRemove }
        [ viewOptions exercises (\options -> onChange { set | options = options }) set.options
        , viewTarget (\target -> onChange { set | target = target }) set.target
        , viewLoad (\load -> onChange { set | load = load }) set.load
        , TextField.view
            { label = "Note"
            , value = Maybe.withDefault "" set.note
            , onInput =
                \note ->
                    onChange
                        { set
                            | note =
                                if note == "" then
                                    Nothing

                                else
                                    Just note
                        }
            }
        ]


viewOptions : List Exercise -> (NonEmpty Exercise -> msg) -> NonEmpty Exercise -> Html msg
viewOptions exercises onChange (( first, others ) as options) =
    let
        choices : List Exercise -> (Exercise -> NonEmpty Exercise) -> List { label : String, chosen : Bool, onPress : msg }
        choices current toOptions =
            current
                ++ List.filter (\{ id } -> NonEmpty.toList options |> List.all (\option -> option.id /= id)) exercises
                |> List.sortBy .name
                |> List.map (\exercise -> { label = exercise.name, chosen = List.member exercise current, onPress = onChange (toOptions exercise) })

        viewOther : Int -> List Exercise -> (Exercise -> NonEmpty Exercise) -> Html msg
        viewOther index current toOptions =
            Select.view
                { label = "Option " ++ String.fromInt (index + 1)
                , options =
                    { label = "No other option", chosen = List.isEmpty current, onPress = NonEmpty.removeAt index options |> Maybe.withDefault options |> onChange }
                        :: choices current toOptions
                }
    in
    Html.div [ Attr.class "flex flex-col gap-4" ]
        (Select.view { label = "Exercise", options = choices [ first ] (\exercise -> NonEmpty.updateAt 0 exercise options) }
            :: List.indexedMap (\index option -> viewOther (index + 1) [ option ] (\exercise -> NonEmpty.updateAt (index + 1) exercise options)) others
            ++ [ viewOther (NonEmpty.length options) [] (\exercise -> NonEmpty.add exercise options) ]
        )


viewTarget : (Target -> msg) -> Target -> Html msg
viewTarget onChange target =
    let
        amount : (Int -> Target) -> List Int -> Int -> List (Html msg)
        amount toTarget choices current =
            [ viewNumber "How much" (toTarget >> Set.targetName) choices (toTarget >> onChange) current ]

        amounts : (Amounts -> Target) -> List Int -> Amounts -> List (Html msg)
        amounts toTarget choices current =
            [ viewNumber "Men" String.fromInt choices (withMen current >> toTarget >> onChange) current.men
            , viewNumber "Women" String.fromInt choices ((\women -> { current | women = women }) >> toTarget >> onChange) current.women
            ]
    in
    viewSideBySide
        (Select.view
            { label = "Target"
            , options =
                [ ( "Repetitions", Reps 10 )
                , ( "Distance", Meters (Set.forEveryone 400) )
                , ( "Calories", Calories (Set.forEveryone 10) )
                , ( "Time", Seconds 30 )
                , ( "As many as you can", AsManyAsYouCan )
                ]
                    |> List.map (\( label, start ) -> { label = label, chosen = isSameKind start target, onPress = onChange start })
            }
            :: (case target of
                    Reps count ->
                        amount Reps repsToChoose count

                    Meters distance ->
                        amounts Meters [ 10, 15, 20, 25, 30, 40, 50, 100, 200, 250, 300, 400, 500, 600, 750, 800, 1000, 1200, 1500, 1600, 2000, 3000, 5000, 10000 ] distance

                    Calories count ->
                        amounts Calories repsToChoose count

                    Seconds seconds ->
                        amount Seconds [ 5, 10, 15, 20, 30, 40, 45, 60, 75, 90, 120, 150, 180, 240, 300, 600 ] seconds

                    AsManyAsYouCan ->
                        []
               )
        )


{-| Women follow until they have an amount of their own.
-}
withMen : Amounts -> Int -> Amounts
withMen amounts men =
    if amounts.women == amounts.men then
        Set.forEveryone men

    else
        { amounts | men = men }


isSameKind : Target -> Target -> Bool
isSameKind one other =
    case ( one, other ) of
        ( Reps _, Reps _ ) ->
            True

        ( Meters _, Meters _ ) ->
            True

        ( Calories _, Calories _ ) ->
            True

        ( Seconds _, Seconds _ ) ->
            True

        ( AsManyAsYouCan, AsManyAsYouCan ) ->
            True

        _ ->
            False


repsToChoose : List Int
repsToChoose =
    List.range 1 30 ++ List.map ((*) 5) (List.range 7 20) ++ [ 120, 150, 200, 250, 300, 400, 500, 1000 ]


viewLoad : (Maybe Load -> msg) -> Maybe Load -> Html msg
viewLoad onChange load =
    let
        options : List { label : String, chosen : Bool, onPress : msg }
        options =
            [ { label = "None", chosen = load == Nothing, onPress = onChange Nothing }
            , { label = "Heavy", chosen = load == Just Heavy, onPress = onChange (Just Heavy) }
            , { label = "In kg", chosen = load /= Nothing && load /= Just Heavy, onPress = onChange (Just (Kilograms { men = 20, women = 15 })) }
            ]

        weight : String -> (Float -> { men : Float, women : Float }) -> Float -> Html msg
        weight label toWeights =
            viewNumber label String.fromFloat weightsToChoose (toWeights >> Kilograms >> Just >> onChange)
    in
    viewSideBySide
        (Select.view { label = "Load", options = options }
            :: (case load of
                    Just (Kilograms weights) ->
                        [ weight "Men" (\men -> { weights | men = men }) weights.men
                        , weight "Women" (\women -> { weights | women = women }) weights.women
                        ]

                    _ ->
                        []
               )
        )


{-| Half kilos only where dumbbells and plates come in them: 2.5, 7.5, 12.5.
-}
weightsToChoose : List Float
weightsToChoose =
    List.sort
        (List.map toFloat (List.range 1 150 ++ List.map ((*) 5) (List.range 31 60))
            ++ List.map (\fives -> toFloat fives * 5 + 2.5) (List.range 0 29)
        )


{-| Also offers the number it has now, which someone else may have chosen.
-}
viewNumber : String -> (number -> String) -> List number -> (number -> msg) -> number -> Html msg
viewNumber label show numbers onChange current =
    Select.view
        { label = label
        , options =
            (if List.member current numbers then
                numbers

             else
                List.sort (current :: numbers)
            )
                |> List.map (\number -> { label = show number, chosen = number == current, onPress = onChange number })
        }


viewSideBySide : List (Html msg) -> Html msg
viewSideBySide =
    Html.div [ Attr.class "flex gap-3" ]


viewGroup : Html.Attribute msg -> { title : String, onRemove : Maybe msg } -> List (Html msg) -> Html msg
viewGroup look { title, onRemove } content =
    Html.div [ Attr.class "flex flex-col", look, Attr.attribute "role" "group", Attr.attribute "aria-label" title ]
        (Html.div [ Attr.class "flex min-h-12 items-center justify-between gap-4" ]
            [ Html.p [ Attr.class "font-strong" ] [ Html.text title ]
            , onRemove |> Maybe.map (\msg -> Html.div [ Attr.class "-mr-3" ] [ Button.close { label = "Remove " ++ String.toLower title, onPress = msg } ]) |> Maybe.withDefault (Html.text "")
            ]
            :: content
        )
