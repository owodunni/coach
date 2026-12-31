module Preferences.ExplanationView exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Preferences.Explanation exposing (Explanation(..), Pressed)
import Preferences.Preference exposing (Preference(..))
import Preferences.PreferenceView as PreferenceView
import Route
import UI.Button as Button
import UI.Link as Link
import UI.Optional as Optional
import UI.Sheet as Sheet
import Wiki.Article as Article
import Wiki.Glossary as Glossary
import Wiki.Word as Word exposing (Definition)


{-| Its words are no links, so that there are only two things to do. The second tap of an accidental double tap would
close it, or press what comes up under the finger. After a reload, going forward can bring it back without what was pressed.
-}
view : { onClose : msg, pressed : Maybe Pressed } -> Explanation -> Html msg
view { onClose, pressed } explanation =
    let
        { article, star, avoid } =
            textsOf explanation pressed
    in
    Html.div [ Attr.class "ignores-double-tap" ]
        [ Sheet.view Sheet.OverScreen
            { title = article.title
            , corner = Html.text ""
            , action =
                Html.div [ Attr.class "flex gap-2" ]
                    [ Link.quiet { label = "Read more", href = Route.toHref (Article.route article) }
                    , Html.div [ Attr.class "grid flex-1" ] [ Button.primary { label = "Got it", onPress = onClose } ]
                    ]
            , onClose = onClose
            }
            [ viewRow Favourite "Favourite" star
            , avoid |> Optional.view (viewRow Avoided "Avoid")
            ]
        ]


viewRow : Preference -> String -> String -> Html msg
viewRow preference title text =
    PreferenceView.viewAbout preference
        (Html.div [ Attr.class "flex flex-col gap-1" ]
            [ Html.h3 [ Attr.class "font-strong" ] [ Html.text title ]
            , Html.p [ Attr.class "text-ink-soft" ] [ Html.text text ]
            ]
        )


textsOf : Explanation -> Maybe Pressed -> { article : Definition, star : String, avoid : Maybe String }
textsOf explanation pressed =
    let
        nameOr : String -> String
        nameOr general =
            pressed |> Maybe.map .name |> Maybe.withDefault general
    in
    case explanation of
        OfExercise ->
            { article = Word.definition Glossary.starOrAvoidExercise
            , star = workoutsWith (nameOr "this exercise")
            , avoid = Just ("You never get " ++ nameOr "this exercise" ++ " in the workout of the day. You get a substitute instead, or another workout.")
            }

        OfBlock ->
            { article = Word.definition Glossary.starOrAvoidBlock
            , star = workoutsWith (nameOr "this block")
            , avoid = Just ("You never get " ++ nameOr "this block" ++ " in the workout of the day. For a main block you get another workout. A warm-up, skill block or cool-down makes way for another one, and the workout stays.")
            }

        OfWorkout ->
            { article = Word.definition Glossary.starOrAvoidWorkout
            , star = "You get " ++ nameOr "this workout" ++ " as the workout of the day more often."
            , avoid =
                pressed
                    |> Maybe.andThen .whyNeverAvoid
                    |> Maybe.withDefault ("You never get " ++ nameOr "this workout" ++ " as the workout of the day, but its blocks can still be in others.")
                    |> Just
            }

        OfEquipment ->
            { article = Word.definition Glossary.starEquipment
            , star = workoutsWith (nameOr "this equipment") ++ " The star also says that you have this equipment. Uncheck it when you train somewhere else: the star stays."
            , avoid = Nothing
            }


{-| The verb never goes with the name, as that can be one or many: "Fran" and "Burpees".
-}
workoutsWith : String -> String
workoutsWith name =
    "Workouts with " ++ name ++ " are the workout of the day more often."
