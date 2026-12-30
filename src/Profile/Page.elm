module Profile.Page exposing (view, viewEquipment)

import Date exposing (Date)
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Filter exposing (Among(..))
import Exercises.ZonesView as ZonesView
import Html exposing (Html)
import Html.Lazy
import Id exposing (ExerciseId)
import Library.Collection exposing (Collection)
import Preferences.Preference as Preference exposing (Preference(..), Preferences)
import Route exposing (Route)
import Today.LastDays as LastDays
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Glossary as Glossary
import Wiki.LinkedText as LinkedText
import Wiki.Links exposing (Links)
import Wiki.Word as Word
import Workouts.Attempt as Attempt
import Workouts.BlockResult exposing (BlockResult)
import Workouts.Prescription as Prescription
import Workouts.Results exposing (Results)


view : Links Route -> { date : Date, collection : Collection, results : Results, equipment : List Equipment, preferences : Preferences, onShowExercises : Among -> msg } -> Html msg
view links { date, collection, results, equipment, preferences, onShowExercises } =
    Screen.view (Html.text "Profile")
        [ Screen.section (Html.text "Trained in the last seven days")
            (Html.Lazy.lazy4 viewTrained links date collection results)
        , RowList.view
            [ RowList.linkWithArrow
                { title = equipmentTitle
                , detail = describe { whenNone = "None yet. Check what you have, and you get workouts with it." } (equipment |> List.map .name |> String.join ", ")
                , href = Route.toHref Route.Equipment
                }
            , viewExercises
                { title = "Favourite exercises"
                , whenNone = "None yet. Press the star of an exercise to get it more often."
                , preference = Favourite
                , onShow = onShowExercises
                }
                (chosen (Preference.favourites preferences).exercises collection)
            , viewExercises
                { title = "Exercises you avoid"
                , whenNone = "None yet. Press the circle with a line through it on the page of an exercise."
                , preference = Avoided
                , onShow = onShowExercises
                }
                (chosen (Preference.avoided preferences).exercises collection)
            ]
        ]


{-| Lazy, as this reads the results, and a clock beside the profile draws the screen again ten times a second.
-}
viewTrained : Links Route -> Date -> Collection -> Results -> Html msg
viewTrained links date collection results =
    let
        done : List BlockResult
        done =
            LastDays.doneLately date { collection = collection, results = results }
    in
    ZonesView.viewOr links
        (if List.isEmpty done then
            "Do a workout, and what it trains gets its colour here."

         else
            "We do not know yet what your exercises train."
        )
        (done |> List.concatMap (.attempt >> Attempt.prescriptionToDo >> Prescription.exercises))


{-| Those that the Library lists, in the same order.
-}
chosen : List ExerciseId -> Collection -> List Exercise
chosen ids { exercises } =
    exercises |> List.filter (\{ id } -> List.member id ids) |> List.sortBy .name


{-| With none chosen it leads to all of them, to choose from.
-}
viewExercises : { title : String, whenNone : String, preference : Preference, onShow : Among -> msg } -> List Exercise -> Html msg
viewExercises { title, whenNone, preference, onShow } exercises =
    RowList.buttonWithArrow
        { title = title
        , detail = describe { whenNone = whenNone } (shorten (List.map .name exercises))
        , onPress =
            onShow
                (if List.isEmpty exercises then
                    Everything

                 else
                    Chosen preference
                )
        }


describe : { whenNone : String } -> String -> String
describe { whenNone } names =
    if names == "" then
        whenNone

    else
        names


{-| The Library lists the others. Equipment is not shortened, because its list folds what you have into groups.
-}
shorten : List String -> String
shorten names =
    if List.length names <= 4 then
        String.join ", " names

    else
        String.join ", " (List.take 3 names) ++ " and " ++ String.fromInt (List.length names - 3) ++ "\u{00A0}more"


viewEquipment : Links Route -> Html msg -> Html msg
viewEquipment links choices =
    Screen.view (LinkedText.viewTitle links (Word.definition Glossary.equipment) equipmentTitle)
        [ Html.p [] (LinkedText.view links "Check what you have, and the workout of the day goes by it. The filter has the same list.")
        , choices
        ]


equipmentTitle : String
equipmentTitle =
    "Equipment you have"
