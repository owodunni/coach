module Wiki.Page exposing (Model, Msg, init, update, viewArticle, viewIntroduction)

import Html exposing (Html)
import Html.Attributes as Attr
import Id exposing (WorkoutId)
import NonEmpty
import Preferences.Preference exposing (Choosable, Preference)
import Preferences.PreferenceView as PreferenceView
import Route exposing (Route)
import Timer.Format as Format exposing (Format)
import UI.Button as Button
import UI.Icon as Icon
import UI.Link as Link
import UI.Optional as Optional
import UI.RowList as RowList
import UI.Screen as Screen
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Drawing as Drawing
import Wiki.Glossary as Glossary
import Wiki.Introduction as Introduction exposing (Introduction)
import Wiki.LinkedText as LinkedText
import Wiki.Links as Links exposing (Links)
import Wiki.Parts exposing (Name(..), Part, Quantity(..))
import Wiki.Picture exposing (Picture(..))
import Wiki.Wheel as Wheel exposing (Wheel)
import Wiki.WheelDrawing as WheelDrawing
import Wiki.Word as Word exposing (Definition, Passage(..))
import Workouts.Score as Score exposing (Measure(..))
import Workouts.Workout exposing (Workout)


{-| The wheel is made when you ask for it, because it composes the workouts of a whole week.
-}
type alias Model =
    { wheel : Maybe Wheel, tapped : Maybe WorkoutId }


type Msg
    = WheelAskedFor
    | StepChosen Wheel.Step
    | StarPressed
    | PreferenceToggled Choosable Preference
    | AnotherPressed
    | NextDayPressed
    | PlaceTapped WorkoutId


init : Model
init =
    { wheel = Nothing, tapped = Nothing }


update : Msg -> Model -> Model
update msg model =
    let
        turned : (Wheel -> Wheel) -> Model
        turned change =
            { wheel = Maybe.map change model.wheel, tapped = Nothing }
    in
    case msg of
        WheelAskedFor ->
            { wheel = Just (Wheel.start ()), tapped = Nothing }

        StepChosen step ->
            turned (Wheel.goTo step)

        StarPressed ->
            turned Wheel.toggleStar

        PreferenceToggled { subject } preference ->
            turned (Wheel.toggle subject preference)

        AnotherPressed ->
            turned Wheel.anotherWorkout

        NextDayPressed ->
            turned Wheel.nextDay

        PlaceTapped id ->
            { model
                | tapped =
                    if model.tapped == Just id then
                        Nothing

                    else
                        Just id
            }


viewIntroduction : Contents -> Html msg
viewIntroduction contents =
    let
        { introduction, sections } =
            contents

        links : Links Route
        links =
            Contents.links contents
    in
    Html.div [ Attr.class "clear-of-bar" ]
        [ Screen.viewHeroTitle (Html.text Introduction.title)
        , viewZoomedIn links introduction.zoomedIn
        , viewPaths links (Contents.articles contents) introduction.paths
        , viewListOfBlocks links introduction.withEveryKind
        , viewRx links introduction
        , viewDifferentRounds links introduction
        , viewFormats links introduction.formats
        , viewBand Neutral
            "Three ways to make an exercise fit you"
            [ paragraph links ("Take " ++ String.toLower introduction.exercise.name ++ ". It needs equipment, and not everyone can do it yet.")
            , Drawing.viewWaysToFit links contents.exercises introduction.exercise
            ]
        , viewFromLibraryToResult links
        , viewEveryWord sections
        ]


viewZoomedIn : Links Route -> Workout -> Html msg
viewZoomedIn links workout =
    viewHero
        [ paragraph links "CrossFit is strength, a metcon, or both, and different every day. That variance, done with intensity, builds your fitness."
        , paragraph links "It turns around the workout of the day, also called the WOD. A box writes a new one on the board every day, the same for everyone. Here the app picks one for you, or puts one together: a composed workout. It fits your filter: your time, your equipment and the style you like."
        , Html.h2 [ Attr.class "text-section" ] [ Html.text "What a workout is made of" ]
        , paragraph links "These are the words this app is built on. Each one here is a closer look at the one before."
        , Drawing.viewZoom links workout
        , Html.p [ Attr.class "text-detail" ]
            (LinkedText.view links "A round takes time. A set has no length: you do your repetitions and stop. Only a set with a time as its target has one. So the widths of the sets are only a sketch.")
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
                        |> List.intersperse (Html.p [ Attr.class "text-center text-icon" ] [ Icon.down ])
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
    Html.div [ Attr.class "flex flex-col gap-1 rounded-card material-outline p-3" ]
        [ Html.h3 [ Attr.class "text-subsection" ] [ Link.name { name = definition.title, href = hrefOf definition } ]
        , parts |> List.filterMap connection |> viewChips
        ]


connection : Part -> Maybe ( Definition, String )
connection { name, quantity } =
    case name of
        Defined definition ->
            Just
                ( definition
                , if quantity == Alternative then
                    ", one of them"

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
                    [ Html.a [ Attr.href (hrefOf definition), Attr.class "flex min-h-11 items-center rounded-box bg-accent-soft px-3" ]
                        [ Html.span []
                            [ Html.span [ Attr.class "font-strong" ] [ Html.text definition.title ]
                            , Html.span [ Attr.class "text-detail" ] [ Html.text addition ]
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
            ("A block is almost a workout of its own, and many workouts can share it. "
                ++ workout.name
                ++ " has "
                ++ String.fromInt (List.length (NonEmpty.toList workout.blocks))
                ++ "."
            )
        , Drawing.viewBlocks links workout
        , viewFact links "The warm-up and the cool-down are blocks too" "Any warm-ups come first, and any cool-downs last. All of them count towards your time, except a warm-up that the app has to put before strength when there is no time left."
        , viewFact links "A skill block leads up to a main block" "Strength, metcon and flow are the main blocks, and a workout has at least one. A skill is an exercise, and a skill block is where you practise it. A pairing says which blocks go well together. Boards often leave out the warm-up and the skills."
        , viewFact links "A block can have a goal" "Such as 5–7 rounds, or less than 10 minutes. It says how the whole block should go. A target is only for one set."
        , viewFact links "Blocks don’t hold blocks" "The clock takes you through one block at a time."
        ]


viewRx : Links Route -> Introduction -> Html msg
viewRx links { asPrescribed, scaled } =
    viewBand Neutral
        "Rx means you did exactly what was prescribed"
        [ paragraph
            links
            "The prescription is what the block asks for, as a box writes it on the board. It is the plan, and stays the same whoever trains. What you did goes in the result."
        , Html.h3 [ Attr.class "text-subsection" ] [ Html.text "One athlete’s result" ]
        , Drawing.viewResult links asPrescribed
        , Html.h3 [ Attr.class "text-subsection" ] [ Html.text "Another athlete’s result" ]
        , Drawing.viewResult links scaled
        , Html.p [ Attr.class "text-detail text-ink-soft" ] [ Html.text "43/30 kg means 43 for men and 30 for women." ]
        , viewFact links "Rx is for the block, not the whole workout" "You can do the strength Rx and scale the metcon."
        , viewFact links "There are two kinds of changes" "A scaling makes the exercise easier, such as a lighter load or a smaller target. A substitute is another exercise in its place. Either way, the block is scaled."
        ]


viewDifferentRounds : Links Route -> Introduction -> Html msg
viewDifferentRounds links { takingTurns, oneAfterTheOther, restsThatDiffer } =
    viewBand Pale
        "The same ten sets make different rounds"
        [ paragraph
            links
            "A set is one go at one exercise, with a target and often a load. A round is one pass through a list of sets, rest included."
        , viewFact links "Taking turns: one block" "One round is a set of each exercise, then rest."
        , Drawing.viewRounds links takingTurns
        , viewFact links "One after the other: two blocks" "One round is a single set, then rest."
        , Html.div [ Attr.class "flex flex-col gap-3" ] (List.map (Drawing.viewRounds links) oneAfterTheOther)
        , viewFact links "Rounds can differ" "21-15-9 is a rep scheme: three rounds, with fewer repetitions each time."
        , viewFact links "The rest can differ too" "Here it comes only halfway. Without rest, the next round starts at once."
        , Drawing.viewRounds links restsThatDiffer
        , viewFact links "One round is enough" "A chipper is a long list of sets you go through once."
        , viewFact links "Each set has its own load" "So the load can climb from round to round, or drop from set to set."
        ]


viewFormats : Links Route -> List ( Definition, Format ) -> Html msg
viewFormats links formats =
    let
        ( endedByAthlete, endedByClock ) =
            List.partition (Tuple.second >> Format.athleteEndsRounds) formats
    in
    viewBand Hero
        "The format decides who ends a round, and what your score is"
        [ Drawing.viewPaceLegend links
        , viewFormatGroup links "You end it, by finishing the sets" endedByAthlete
        , viewFormatGroup links "The clock ends it" endedByClock
        , Html.div [ Attr.class "flex flex-col gap-2" ]
            [ Html.h3 [ Attr.class "text-section" ] [ Html.text "A video ends it" ]
            , viewScored links "In a follow-along, a video leads instead of the clock." ByCompletion
            ]
        , Html.div [ Attr.class "flex flex-col gap-2" ]
            [ Html.h3 [ Attr.class "text-section" ] [ Html.text "Whatever the format" ]
            , viewScored links "In strength with a load, the weight is what counts." (ByLoad { withoutLoad = ByCompletion })
            , viewScored links "Nobody ranks a warm-up, a skill block or a cool-down." ByCompletion
            ]
        ]


viewFormatGroup : Links Route -> String -> List ( Definition, Format ) -> Html msg
viewFormatGroup links title formats =
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (Html.h3 [ Attr.class "text-section" ] [ Html.text title ]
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
               , Html.strong [ Attr.class "text-on-hero-score" ]
                    (LinkedText.view links ("Score: " ++ Drawing.scoredBy measure ++ "."))
               ]
        )


viewFromLibraryToResult : Links Route -> Html msg
viewFromLibraryToResult links =
    viewBand Pale
        "From the library to a result"
        [ RowList.numbered
            ([ Word.definition Glossary.library
             , Word.definition Glossary.filter
             , Word.definition Glossary.workoutOfTheDay
             , Word.definition Glossary.briefing
             , Word.definition Glossary.clock
             , Word.definition Glossary.result
             ]
                |> List.map
                    (\definition ->
                        Html.div []
                            [ Html.h3 [ Attr.class "text-subsection" ] [ LinkedText.viewTitleOf links definition ]
                            , paragraph (Links.without (Article.route definition) links) definition.summary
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
                    [ Html.h3 [ Attr.class "text-subsection" ] [ Html.text title ]
                    , articles |> List.map (\{ definition } -> ( definition, "" )) |> viewChips
                    ]
            )
            sections
        )


viewArticle : Contents -> Model -> Article -> Html Msg
viewArticle contents model { definition, parts, picture } =
    let
        ( alternatives, others ) =
            List.partition (\{ quantity } -> quantity == Alternative) parts

        links : Links Route
        links =
            Contents.links contents |> Links.without (Article.route definition)
    in
    Html.div [ Attr.class "clear-of-bar" ]
        [ Screen.viewHeroTitle (Html.text definition.title)
        , viewHero [ Html.p [ Attr.class "text-lead" ] (LinkedText.view links definition.summary) ]
        , Html.div [ Attr.class "mx-auto flex max-w-page flex-col gap-4 px-4 py-5" ]
            (List.map (viewPassage links) definition.details
                ++ [ Optional.when (definition == Word.definition Glossary.pickingAWorkout) (viewPicking links model)
                   , viewWhereToGo contents.introduction definition
                   , picture |> Optional.view (viewPicture links contents)
                   , Screen.sectionUnlessEmpty (Html.text "What it has") (viewParts links) others
                   , Screen.sectionUnlessEmpty (Html.text "One of these") (viewParts links) alternatives
                   , Screen.sectionUnlessEmpty (Html.text "Where it is used") viewLinks (List.filter (Article.mentions definition) (Contents.articles contents))
                   , RowList.view
                        [ RowList.linkWithArrow
                            { title = Introduction.title
                            , detail = "How the words connect, and a list of them all"
                            , href = Route.toHref Route.Wiki
                            }
                        ]
                   ]
            )
        ]


viewPassage : Links Route -> Passage -> Html msg
viewPassage links passage =
    let
        viewTexts : List String -> Html msg
        viewTexts =
            List.map (paragraph links) >> Html.div [ Attr.class "flex flex-col gap-4" ]
    in
    case passage of
        General texts ->
            viewTexts texts

        About preference texts ->
            PreferenceView.viewAbout preference (viewTexts texts)


viewPicking : Links Route -> Model -> Html Msg
viewPicking links { wheel, tapped } =
    Screen.section (Html.text "See how it is picked")
        (case wheel of
            Just started ->
                WheelDrawing.view links
                    { onStep = StepChosen, onStar = StarPressed, onToggle = PreferenceToggled, onAnother = AnotherPressed, onNextDay = NextDayPressed, onTap = PlaceTapped }
                    { tapped = tapped }
                    started

            Nothing ->
                Html.div [ Attr.class "flex flex-col gap-3" ]
                    [ paragraph links "Go through the steps on a wheel, with an example."
                    , Button.primary { label = "Try the wheel", onPress = WheelAskedFor }
                    ]
        )


viewPicture : Links Route -> Contents -> Picture -> Html msg
viewPicture links contents picture =
    Screen.section (Html.text (pictureTitle picture)) (Drawing.view links contents.exercises picture)


pictureTitle : Picture -> String
pictureTitle picture =
    case picture of
        OneZone _ ->
            "Where it is"

        OneMuscle _ ->
            "Where it is"

        Zoom _ ->
            "For example"

        Blocks _ ->
            "For example"

        Rounds _ ->
            "For example"

        PartsOfSet _ ->
            "For example"

        Pace _ ->
            "For example"

        Result _ ->
            "For example"

        WaysToFit _ ->
            "For example"

        Chances _ ->
            "Chances to be picked"

        Muscles _ ->
            "For example"

        Scores _ ->
            "For example"


viewWhereToGo : Introduction -> Definition -> Html msg
viewWhereToGo { fromLibrary } definition =
    [ ( Word.definition Glossary.workoutOfTheDay, "See today’s workout", Route.Today )
    , ( Word.definition Glossary.workoutOfTheDay, "Read about composed workouts", Article.route (Word.definition Glossary.composedWorkout) )
    , ( Word.definition Glossary.pickingAWorkout, "See today’s workout", Route.Today )
    , ( Word.definition Glossary.favourite, "Choose your equipment", Route.Equipment )
    , ( Word.definition Glossary.starEquipment, "Choose your equipment", Route.Equipment )
    , ( Word.definition Glossary.equipment, "Choose your equipment", Route.Equipment )
    , ( Word.definition Glossary.history, "See your history", Route.Today )
    , ( Word.definition Glossary.filter, "Choose your filter", Route.Today )
    , ( Word.definition Glossary.workout, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.benchmark, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.block, "See all blocks", Route.Blocks )
    , ( Word.definition Glossary.pairing, "See all blocks", Route.Blocks )
    , ( Word.definition Glossary.library, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.ownWorkout, "See all workouts", Route.Workouts )
    , ( Word.definition Glossary.briefing, "Open the briefing of " ++ fromLibrary.name, Route.Workout fromLibrary.id )
    , ( Word.definition Glossary.exercise, "See all exercises", Route.Library )
    , ( Word.definition Glossary.library, "See all exercises", Route.Library )
    , ( Word.definition Glossary.wiki, "See all exercises and words", Route.Library )
    , ( Word.definition Glossary.timer, "Open the timer", Route.Timer )
    , ( Word.definition Glossary.push, "Read about pull", Article.route (Word.definition Glossary.pull) )
    , ( Word.definition Glossary.pull, "Read about push", Article.route (Word.definition Glossary.push) )
    ]
        ++ List.map (\shownOn -> ( shownOn, "Read about picking a workout", Article.route (Word.definition Glossary.pickingAWorkout) ))
            [ Word.definition Glossary.workoutOfTheDay
            , Word.definition Glossary.composedWorkout
            , Word.definition Glossary.favourite
            , Word.definition Glossary.avoided
            , Word.definition Glossary.starEquipment
            , Word.definition Glossary.starOrAvoidExercise
            , Word.definition Glossary.starOrAvoidBlock
            , Word.definition Glossary.starOrAvoidWorkout
            ]
        |> List.filter (\( shownOn, _, _ ) -> shownOn == definition)
        |> List.map (\( _, label, route ) -> { title = label, detail = "", href = Route.toHref route })
        |> (\rows ->
                Optional.unless (List.isEmpty rows)
                    (RowList.view (List.map RowList.linkWithArrow rows))
           )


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
                    RowList.linkWithArrow { title = definition.title ++ quantityName quantity, detail = definition.summary, href = hrefOf definition }

                Plain title ->
                    Html.p [ Attr.class "px-4 py-2 font-strong" ] (LinkedText.view links (title ++ quantityName quantity))
        )
        >> RowList.view


hrefOf : Definition -> String
hrefOf =
    Article.route >> Route.toHref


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
    | Hero


viewHero : List (Html msg) -> Html msg
viewHero =
    viewGround (Attr.class "pt-8 pb-5") Hero


viewBand : Ground -> String -> List (Html msg) -> Html msg
viewBand ground title content =
    Html.section [ Attr.attribute "aria-label" title ]
        [ viewGround (Attr.class "py-6") ground (Html.h2 [ Attr.class "text-heading text-balance" ] [ Html.text title ] :: content) ]


viewGround : Html.Attribute msg -> Ground -> List (Html msg) -> Html msg
viewGround padding ground content =
    Html.div
        [ Attr.class
            (case ground of
                Neutral ->
                    "bg-surface"

                Pale ->
                    "bg-accent-soft"

                Hero ->
                    "material-hero"
            )
        ]
        [ Html.div [ Attr.class "mx-auto flex max-w-page flex-col gap-4 px-4", padding ] content ]


viewFact : Links Route -> String -> String -> Html msg
viewFact links title text =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "text-subsection" ] [ Html.text title ]
        , paragraph links text
        ]


paragraph : Links Route -> String -> Html msg
paragraph links text =
    Html.p [] (LinkedText.view links text)
