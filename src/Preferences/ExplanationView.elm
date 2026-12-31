module Preferences.ExplanationView exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr
import Preferences.Explanation exposing (Explanation(..))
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
close it, or press what comes up under the finger.
-}
view : { onClose : msg } -> Explanation -> Html msg
view { onClose } explanation =
    let
        { article, star, avoid } =
            textsOf explanation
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


textsOf : Explanation -> { article : Definition, star : String, avoid : Maybe String }
textsOf explanation =
    case explanation of
        OfExercise ->
            { article = Word.definition Glossary.starOrAvoidExercise
            , star = "Workouts with it are the workout of the day more often."
            , avoid = Just "It is never in the workout of the day. A substitute takes its place, or you get another workout."
            }

        OfBlock ->
            { article = Word.definition Glossary.starOrAvoidBlock
            , star = "Workouts with it are the workout of the day more often."
            , avoid = Just "Workouts with it as a main block are never the workout of the day. A warm-up, skill block or cool-down makes way for another, and the workout stays."
            }

        OfWorkout ->
            { article = Word.definition Glossary.starOrAvoidWorkout
            , star = "It is the workout of the day more often."
            , avoid = Just "It is never the workout of the day, but its blocks can still be in others. A composed workout cannot be avoided, only its blocks."
            }

        OfEquipment ->
            { article = Word.definition Glossary.starEquipment
            , star = "Workouts that need it are the workout of the day more often. The star also says that you have it. Uncheck it when you train somewhere else: the star stays."
            , avoid = Nothing
            }
