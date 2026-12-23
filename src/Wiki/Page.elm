module Wiki.Page exposing (Contents, viewArticle, viewIntroduction)

import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Timer.Format as Format exposing (Format)
import UI.Button as Button
import UI.RowList as RowList
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Drawing as Drawing
import Wiki.Glossary as Glossary
import Wiki.Introduction exposing (Introduction)
import Wiki.LinkedText as LinkedText
import Wiki.Links as Links exposing (Links)
import Wiki.Parts exposing (Name(..), Part, Quantity(..))
import Wiki.Word as Word exposing (Definition)
import Workouts.Score as Score exposing (Measure(..))
import Workouts.Workout as Workout exposing (Workout)


type alias Contents =
    { introduction : Introduction
    , sections : List Section
    , exercises : List Exercise
    }


linksIn : Contents -> Links Route
linksIn { introduction, sections, exercises } =
    List.concat
        [ articlesIn sections |> List.map (\{ definition } -> ( definition.title, routeOf definition ))
        , exercises |> List.map (\{ id, name } -> ( name, Route.Exercise id ))
        , Equipment.all |> List.map (\equipment -> ( Equipment.name equipment, routeOf (Word.definition Glossary.equipment) ))
        , [ ( introduction.withEveryKind.name, Route.Workout introduction.withEveryKind.id ) ]
        ]
        |> Links.fromNames


articlesIn : List Section -> List Article
articlesIn =
    List.concatMap .articles


viewIntroduction : Contents -> Html msg
viewIntroduction contents =
    let
        { introduction, sections } =
            contents

        links : Links Route
        links =
            linksIn contents
    in
    Html.main_ []
        [ viewZoomedIn links introduction.zoomedIn
        , viewPaths links (articlesIn sections) introduction.paths
        , viewListOfBlocks links introduction.withEveryKind
        , viewRx links introduction
        , viewDifferentRounds links introduction
        , viewFormats links introduction.formats
        , viewBand Neutral
            "Three ways to make an exercise fit you"
            [ paragraph links ("Take " ++ String.toLower introduction.exercise.name ++ ". It needs equipment, and not everyone can do it yet.")
            , Drawing.viewWaysToFit links introduction.exercise
            ]
        , viewFromLibraryToResult links
        , viewEveryWord sections
        ]


viewZoomedIn : Links Route -> Workout -> Html msg
viewZoomedIn links workout =
    viewHero "The language of CrossFit"
        [ paragraph links "These are the words this app is built on. Each one here is a closer look at the one before."
        , Drawing.viewZoom links workout
        , Html.p [ Attr.class "text-sm" ]
            (LinkedText.view links "A round takes time. A set has no length: you do your repetitions and stop, so the widths of the sets are only a sketch.")
        ]


viewPaths : Links Route -> List Article -> List (List Definition) -> Html msg
viewPaths links articles paths =
    viewBand Neutral
        "How the words connect"
        (paragraph links "Read from the top. Each word is made of the ones below it, and the arrow follows one of them. Tap a word to read more."
            :: List.map
                (\path ->
                    articles
                        |> List.filter (\{ definition } -> List.member definition path)
                        |> List.sortBy (\{ definition } -> positionIn path definition)
                        |> List.map viewConnections
                        |> List.intersperse (Html.p [ Attr.class "text-center text-xl leading-none", Attr.attribute "aria-hidden" "true" ] [ Html.text "↓" ])
                        |> Html.div [ Attr.class "flex flex-col gap-2" ]
                )
                paths
        )


positionIn : List Definition -> Definition -> Int
positionIn path definition =
    path
        |> List.indexedMap Tuple.pair
        |> List.filter (\( _, candidate ) -> candidate == definition)
        |> List.map Tuple.first
        |> List.sum


viewConnections : Article -> Html msg
viewConnections { definition, parts } =
    Html.div [ Attr.class "flex flex-col gap-1 rounded-xl border-2 border-line p-3" ]
        [ Html.h3 []
            [ Html.a [ Attr.href (hrefOf definition), Attr.class "flex min-h-11 items-center text-lg font-bold underline underline-offset-4" ] [ Html.text definition.title ] ]
        , parts |> List.filterMap connection |> viewChips
        ]


connection : Part -> Maybe ( Definition, String )
connection { name, quantity } =
    case name of
        Defined definition ->
            Just
                ( definition
                , if quantity == Alternative then
                    ", an option"

                  else
                    quantityName quantity
                )

        Plain _ ->
            Nothing


viewChips : List ( Definition, String ) -> Html msg
viewChips chips =
    Html.ul [ Attr.class "flex flex-wrap gap-2" ]
        (List.map
            (\( definition, addition ) ->
                Html.li []
                    [ Html.a [ Attr.href (hrefOf definition), Attr.class "flex min-h-11 items-center rounded-lg bg-pale px-3" ]
                        [ Html.span []
                            [ Html.span [ Attr.class "font-semibold" ] [ Html.text definition.title ]
                            , Html.span [ Attr.class "text-sm" ] [ Html.text addition ]
                            ]
                        ]
                    ]
            )
            chips
        )


viewListOfBlocks : Links Route -> Workout -> Html msg
viewListOfBlocks links workout =
    viewBand Pale
        "A workout is a list of blocks"
        [ paragraph links
            ("A block is almost a workout of its own, but it goes by its kind instead of a name. "
                ++ workout.name
                ++ " has "
                ++ String.fromInt (List.length (NonEmpty.toList (Workout.blocks workout)))
                ++ "."
            )
        , Drawing.viewBlocks links workout
        , viewFact links "The warm-up is a block of the workout" "There is at most one warm-up, and it comes first. It counts towards your time."
        , viewFact links "A skill block leads up to a main block" "Strength and metcon are the main blocks, and a workout has at least one. A skill is an exercise, and a skill block is where you practise it. Boards often leave out the warm-up and the skills."
        , viewFact links "Blocks don’t hold blocks" "The clock takes you through one block at a time."
        ]


viewRx : Links Route -> Introduction -> Html msg
viewRx links { asPrescribed, scaled } =
    viewBand Neutral
        "Rx means you did exactly what was prescribed"
        [ paragraph
            links
            "The prescription is what the block asks for, as written on the board. It is the plan, and stays the same whoever trains. What you did goes in the result."
        , Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text "One athlete’s result" ]
        , Drawing.viewResult links asPrescribed
        , Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text "Another athlete’s result" ]
        , Drawing.viewResult links scaled
        , Html.p [ Attr.class "text-sm text-ink-soft" ] [ Html.text "43/30 kg means 43 for men and 30 for women." ]
        , viewFact links "Rx is for the block, not the whole workout" "You can do the strength Rx and scale the metcon."
        , viewFact links "The result keeps what you changed" "A scaling says it was your level, a substitute that it was your equipment, so “scaled” never hides the reason."
        ]


viewDifferentRounds : Links Route -> Introduction -> Html msg
viewDifferentRounds links { takingTurns, oneAfterTheOther } =
    viewBand Pale
        "The same ten sets make different rounds"
        [ paragraph
            links
            "A set is one go at one exercise, with a target and often a load. A round is one pass through the block’s sets, rest included."
        , viewFact links "Taking turns: one block" "One round is a set of each exercise, then rest."
        , Drawing.viewRounds links takingTurns
        , viewFact links "One after the other: two blocks" "One round is a single set, then rest."
        , Html.div [ Attr.class "flex flex-col gap-3" ] (List.map (Drawing.viewRounds links) oneAfterTheOther)
        , viewFact links "Rounds can differ" "21-15-9 is a rep scheme: three rounds, with fewer repetitions each time."
        , viewFact links "One round is enough" "A chipper is a long list of sets you go through once."
        , viewFact links "Each set has its own load" "So the load can climb from round to round, or drop from set to set."
        ]


viewFormats : Links Route -> List ( Definition, Format ) -> Html msg
viewFormats links formats =
    let
        ( endedByAthlete, endedByClock ) =
            List.partition (Tuple.second >> Format.athleteEndsRounds) formats
    in
    viewBand Field
        "The format decides who ends a round, and what your score is"
        [ Drawing.viewPaceLegend links
        , viewFormatGroup links "You end it, by finishing the sets" endedByAthlete
        , viewFormatGroup links "The clock ends it" endedByClock
        , Html.div [ Attr.class "flex flex-col gap-2" ]
            [ Html.h3 [ Attr.class "text-xl font-bold" ] [ Html.text "Whatever the format" ]
            , viewScored links "In strength with a load, the weight is what counts." (ByLoad { withoutLoad = ByCompletion })
            , viewScored links "Nobody ranks a warm-up or a skill block." ByCompletion
            ]
        ]


viewFormatGroup : Links Route -> String -> List ( Definition, Format ) -> Html msg
viewFormatGroup links title formats =
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (Html.h3 [ Attr.class "text-xl font-bold" ] [ Html.text title ]
            :: List.map
                (\( definition, format ) ->
                    Html.div [ Attr.class "flex flex-col gap-2" ]
                        [ Drawing.viewPace format
                        , viewScored links (definition.title ++ ". " ++ definition.summary) (Score.measureFormat format)
                        ]
                )
                formats
        )


viewScored : Links Route -> String -> Measure -> Html msg
viewScored links text measure =
    Html.p []
        (LinkedText.view links text
            ++ [ Html.text " "
               , Html.strong [ Attr.class "font-semibold text-on-field-score" ]
                    (LinkedText.view links ("Score: " ++ scoredBy measure ++ "."))
               ]
        )


scoredBy : Measure -> String
scoredBy measure =
    case measure of
        ByTime ->
            "your time, or how far you were at the cap"

        ByRounds ->
            "rounds plus extra repetitions, such as 7 + 14"

        ByFinishing ->
            "completed, or how far you were at the cap"

        ByLoad _ ->
            "the heaviest load"

        ByCompletion ->
            "completed"


viewFromLibraryToResult : Links Route -> Html msg
viewFromLibraryToResult links =
    viewBand Pale
        "From the library to a result"
        [ Html.ol [ Attr.class "flex flex-col gap-4" ]
            ([ Word.definition Glossary.library
             , Word.definition Glossary.filter
             , Word.definition Glossary.workoutOfTheDay
             , Word.definition Glossary.briefing
             , Word.definition Glossary.clock
             , Word.definition Glossary.result
             ]
                |> List.indexedMap
                    (\index definition ->
                        Html.li [ Attr.class "flex gap-3 border-t-2 border-line pt-3" ]
                            [ Html.span [ Attr.class "w-6 shrink-0 text-2xl leading-tight font-bold", Attr.attribute "aria-hidden" "true" ] [ Html.text (String.fromInt (index + 1)) ]
                            , Html.div []
                                [ Html.h3 [ Attr.class "text-lg font-bold" ] (LinkedText.view links definition.title)
                                , paragraph (Links.without (routeOf definition) links) definition.summary
                                ]
                            ]
                    )
            )
        , paragraph
            links
            "The clock moves through phases: get ready, work and rest. A cue is the sound when one ends or begins, and a split is the time you worked on one round."
        ]


viewEveryWord : List Section -> Html msg
viewEveryWord sections =
    viewBand Neutral
        "Every word"
        (List.map
            (\{ title, articles } ->
                Html.div [ Attr.class "flex flex-col gap-3" ]
                    [ Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text title ]
                    , articles |> List.map (\{ definition } -> ( definition, "" )) |> viewChips
                    ]
            )
            sections
        )


viewArticle : Contents -> Article -> Html msg
viewArticle contents { definition, parts, picture } =
    let
        ( alternatives, others ) =
            List.partition (\{ quantity } -> quantity == Alternative) parts

        links : Links Route
        links =
            linksIn contents |> Links.without (routeOf definition)
    in
    Html.main_ []
        [ viewHero definition.title [ Html.p [ Attr.class "text-lg" ] (LinkedText.view links definition.summary) ]
        , Html.div [ Attr.class "mx-auto flex max-w-md flex-col gap-6 px-4 py-8" ]
            (List.map (paragraph links) definition.details
                ++ [ viewScreens contents.introduction definition
                   , picture |> Maybe.map (Drawing.view links >> viewPart "For example") |> Maybe.withDefault (Html.text "")
                   , viewUnlessEmpty "What it has" (viewParts links) others
                   , viewUnlessEmpty "One of these" (viewParts links) alternatives
                   , viewUnlessEmpty "Where it is used" viewLinks (List.filter (Article.mentions definition) (articlesIn contents.sections))
                   ]
            )
        ]


viewScreens : Introduction -> Definition -> Html msg
viewScreens { withEveryKind } definition =
    [ ( Word.definition Glossary.workoutOfTheDay, "See today’s workout", Route.Today )
    , ( Word.definition Glossary.filter, "Choose your filter", Route.Today )
    , ( Word.definition Glossary.workout, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.library, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.briefing, "Open the briefing of " ++ withEveryKind.name, Route.Workout withEveryKind.id )
    , ( Word.definition Glossary.exercise, "See all exercises", Route.Exercises )
    , ( Word.definition Glossary.library, "See all exercises", Route.Exercises )
    , ( Word.definition Glossary.timer, "Open the timer", Route.Timer )
    ]
        |> List.filter (\( shownOn, _, _ ) -> shownOn == definition)
        |> List.map (\( _, label, route ) -> Button.link { label = label, href = Route.toHref route })
        |> viewUnlessNone


viewUnlessNone : List (Html msg) -> Html msg
viewUnlessNone buttons =
    if List.isEmpty buttons then
        Html.text ""

    else
        Html.div [ Attr.class "flex flex-col gap-3" ] buttons


viewUnlessEmpty : String -> (List a -> Html msg) -> List a -> Html msg
viewUnlessEmpty title viewItems items =
    if List.isEmpty items then
        Html.text ""

    else
        viewPart title (viewItems items)


viewPart : String -> Html msg -> Html msg
viewPart title content =
    Html.section [ Attr.class "flex flex-col gap-3" ]
        [ Html.h2 [ Attr.class "text-xl font-bold" ] [ Html.text title ]
        , content
        ]


viewLinks : List Article -> Html msg
viewLinks =
    List.map (\{ definition } -> { title = definition.title, detail = definition.summary, href = hrefOf definition })
        >> RowList.links


viewParts : Links Route -> List Part -> Html msg
viewParts links =
    List.map
        (\{ name, quantity } ->
            case name of
                Defined definition ->
                    RowList.link { title = definition.title ++ quantityName quantity, detail = definition.summary, href = hrefOf definition }

                Plain title ->
                    Html.p [ Attr.class "px-4 py-1 font-semibold" ] (LinkedText.view links (title ++ quantityName quantity))
        )
        >> RowList.view


hrefOf : Definition -> String
hrefOf =
    routeOf >> Route.toHref


routeOf : Definition -> Route
routeOf definition =
    Route.Article (Article.idOf definition)


quantityName : Quantity -> String
quantityName quantity =
    case quantity of
        One ->
            ""

        Optional ->
            ", if any"

        OneOrMore ->
            ", one or more"

        AnyNumber ->
            ", any number"

        HowMany ->
            ", how many"

        HowLong ->
            ", how long"

        Alternative ->
            ""


type Ground
    = Neutral
    | Pale
    | Field


viewHero : String -> List (Html msg) -> Html msg
viewHero title content =
    viewGround Field (Html.h1 [ Attr.class "text-3xl font-bold" ] [ Html.text title ] :: content)


viewBand : Ground -> String -> List (Html msg) -> Html msg
viewBand ground title content =
    Html.section [ Attr.attribute "aria-label" title ]
        [ viewGround ground (Html.h2 [ Attr.class "text-2xl font-bold text-balance" ] [ Html.text title ] :: content) ]


viewGround : Ground -> List (Html msg) -> Html msg
viewGround ground content =
    Html.div
        [ Attr.class
            (case ground of
                Neutral ->
                    "bg-surface"

                Pale ->
                    "bg-pale"

                Field ->
                    "bg-field text-on-field"
            )
        ]
        [ Html.div [ Attr.class "mx-auto flex max-w-md flex-col gap-5 px-4 py-8" ] content ]


viewFact : Links Route -> String -> String -> Html msg
viewFact links title text =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text title ]
        , paragraph links text
        ]


paragraph : Links Route -> String -> Html msg
paragraph links text =
    Html.p [] (LinkedText.view links text)
