module UI.Picker exposing (view, viewWith)

import Html exposing (Html)
import Html.Attributes as Attr
import UI.Button as Button
import UI.RowList as RowList
import UI.Screen as Screen
import UI.Select as Select


{-| Chooses some of the options, by their ids.
-}
view :
    { title : Html msg, label : String, onChange : List String -> msg }
    -> { chosen : List String, options : List { id : String, name : String } }
    -> Html msg
view =
    viewWith (\_ -> Html.text "")


{-| With something more to say about each that is chosen, below its name.
-}
viewWith :
    ({ id : String, name : String } -> Html msg)
    -> { title : Html msg, label : String, onChange : List String -> msg }
    -> { chosen : List String, options : List { id : String, name : String } }
    -> Html msg
viewWith viewMore { title, label, onChange } { chosen, options } =
    Screen.section title
        (Html.div [ Attr.class "flex flex-col gap-3" ]
            [ case List.filter (\{ id } -> List.member id chosen) options of
                [] ->
                    Html.text ""

                shown ->
                    shown
                        |> List.map
                            (\{ id, name } ->
                                Html.div [ Attr.class "pr-1 pl-4" ]
                                    [ Html.div [ Attr.class "flex min-h-12 items-center justify-between gap-2" ]
                                        [ Html.text name
                                        , Button.close { label = "Remove " ++ name, onPress = onChange (List.filter ((/=) id) chosen) }
                                        ]
                                    , viewMore { id = id, name = name }
                                    ]
                            )
                        |> RowList.view
            , Select.view
                { label = label
                , options =
                    { label = "Choose one", chosen = True, onPress = onChange chosen }
                        :: (options
                                |> List.filter (\{ id } -> not (List.member id chosen))
                                |> List.map (\{ id, name } -> { label = name, chosen = False, onPress = onChange (chosen ++ [ id ]) })
                           )
                }
            ]
        )
