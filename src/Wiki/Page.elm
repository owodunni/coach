module Wiki.Page exposing (viewArticle, viewIntroduction)

import Html exposing (Html)
import Html.Attributes as Attr
import NonEmpty
import Route exposing (Route)
import Timer.Format as Format exposing (Format)
import UI.RowList as RowList
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Drawing as Drawing
import Wiki.Glossary as Glossary
import Wiki.Introduction exposing (Introduction)
import Wiki.Parts exposing (Name(..), Part, Quantity(..))
import Wiki.Word as Word exposing (Definition, Word)
import Workouts.Score as Score exposing (Measure(..))
import Workouts.Workout as Workout exposing (Workout)


viewIntroduction : Introduction -> List Section -> Html msg
viewIntroduction introduction sections =
    Html.main_ []
        [ viewZoomedIn introduction.zoomedIn
        , viewPaths (List.concatMap .articles sections) introduction.paths
        , viewListOfBlocks introduction.withEveryKind
        , viewRx introduction
        , viewDifferentRounds introduction
        , viewFormats introduction.formats
        , viewBand Neutral
            "Three ways to make an exercise fit you"
            [ paragraph
                [ Html.text "Take "
                , viewLink (Route.Exercise introduction.exercise.id) (String.toLower introduction.exercise.name)
                , Html.text ". It needs "
                , word Glossary.equipment "equipment"
                , Html.text ", and not everyone can do it yet."
                ]
            , Drawing.viewWaysToFit introduction.exercise
            ]
        , viewFromLibraryToResult
        , viewEveryWord sections
        ]


viewZoomedIn : Workout -> Html msg
viewZoomedIn workout =
    viewHero "The language of CrossFit"
        [ paragraph [ Html.text "These are the words this app is built on. Each one here is a closer look at the one before." ]
        , Drawing.viewZoom workout
        , Html.p [ Attr.class "text-sm" ]
            [ Html.text "A round takes time. A set has no length: you do your repetitions and stop, so the widths of the sets are only a sketch." ]
        ]


viewPaths : List Article -> List (List Definition) -> Html msg
viewPaths articles paths =
    viewBand Neutral
        "How the words connect"
        (paragraph [ Html.text "Read from the top. Each word is made of the ones in its box, and the arrow follows one of them. Tap a word to read more." ]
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


viewListOfBlocks : Workout -> Html msg
viewListOfBlocks workout =
    viewBand Pale
        "A workout is a list of blocks"
        [ paragraph
            [ Html.text "A "
            , word Glossary.block "block"
            , Html.text " is almost a workout of its own, but it goes by its "
            , word Glossary.kind "kind"
            , Html.text " instead of a name. "
            , viewLink (Route.Workout workout.id) workout.name
            , Html.text (" has " ++ String.fromInt (List.length (NonEmpty.toList (Workout.blocks workout))) ++ ".")
            ]
        , Drawing.viewBlocks workout
        , viewFact "The warm-up is a block of the workout"
            [ Html.text "There is at most one "
            , word Glossary.warmUp "warm-up"
            , Html.text ", and it comes first. It counts towards your time."
            ]
        , viewFact "A skill block leads up to a main block"
            [ word Glossary.strength "Strength"
            , Html.text " and "
            , word Glossary.metcon "metcon"
            , Html.text " are the "
            , word Glossary.mainBlock "main blocks"
            , Html.text ", and a workout has at least one. A "
            , word Glossary.skill "skill"
            , Html.text " is an exercise, and a "
            , word Glossary.skillBlock "skill block"
            , Html.text " is where you practise it. Boards often leave out the warm-up and the skills."
            ]
        , viewFact "Blocks don’t hold blocks" [ Html.text "The clock runs one block at a time, then offers the next." ]
        ]


viewRx : Introduction -> Html msg
viewRx { asPrescribed, scaled } =
    viewBand Neutral
        "Rx means you did exactly what was prescribed"
        [ paragraph
            [ Html.text "The "
            , word Glossary.prescription "prescription"
            , Html.text " is what the block asks for, as written on the board. It is the plan, and never changes when someone trains. What you did goes in the "
            , word Glossary.result "result"
            , Html.text "."
            ]
        , Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text "One athlete’s result" ]
        , Drawing.viewResult asPrescribed
        , Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text "Another athlete’s result" ]
        , Drawing.viewResult scaled
        , Html.p [ Attr.class "text-sm text-ink-soft" ] [ Html.text "43/30 kg means 43 for men and 30 for women." ]
        , viewFact "Rx is for the block, not the whole workout"
            [ Html.text "You can do the strength "
            , word Glossary.rx "Rx"
            , Html.text " and scale the metcon."
            ]
        , viewFact "The result keeps what you changed"
            [ Html.text "A "
            , word Glossary.scaling "scaling"
            , Html.text " says it was your level, a "
            , word Glossary.substitute "substitute"
            , Html.text " that it was your equipment, so “"
            , word Glossary.scaled "scaled"
            , Html.text "” never hides the reason."
            ]
        ]


viewDifferentRounds : Introduction -> Html msg
viewDifferentRounds { takingTurns, oneAfterTheOther } =
    viewBand Pale
        "The same ten sets make different rounds"
        [ paragraph
            [ Html.text "A "
            , word Glossary.set "set"
            , Html.text " is one go at one exercise, with a "
            , word Glossary.target "target"
            , Html.text " and often a "
            , word Glossary.load "load"
            , Html.text ". A "
            , word Glossary.round "round"
            , Html.text " is one pass through the block’s sets, "
            , word Glossary.rest "rest"
            , Html.text " included."
            ]
        , viewFact "Taking turns: one block" [ Html.text "One round is a set of each exercise, then rest." ]
        , Drawing.viewRounds takingTurns
        , viewFact "One after the other: two blocks" [ Html.text "One round is a single set, then rest." ]
        , Html.div [ Attr.class "flex flex-col gap-3" ] (List.map Drawing.viewRounds oneAfterTheOther)
        , viewFact "Rounds can differ"
            [ Html.text "21-15-9 is a "
            , word Glossary.repScheme "rep scheme"
            , Html.text ": three rounds, with fewer repetitions each time."
            ]
        , viewFact "One round is enough"
            [ Html.text "A "
            , word Glossary.chipper "chipper"
            , Html.text " is a long list of sets you go through once."
            ]
        , viewFact "Each set has its own load" [ Html.text "So the load can climb from round to round, or drop from set to set." ]
        ]


viewFormats : List ( Definition, Format ) -> Html msg
viewFormats formats =
    let
        ( endedByAthlete, endedByClock ) =
            List.partition (Tuple.second >> Format.athleteEndsRounds) formats
    in
    viewBand Field
        "The format decides who ends a round, and what your score is"
        [ Drawing.viewPaceLegend
        , viewFormatGroup "You end it, by finishing the sets" endedByAthlete
        , viewFormatGroup "The clock ends it" endedByClock
        , Html.div [ Attr.class "flex flex-col gap-2" ]
            [ Html.h3 [ Attr.class "text-xl font-bold" ] [ Html.text "Whatever the format" ]
            , paragraph [ Html.text "In strength with a load, the weight is what counts. ", viewScore (ByLoad { withoutLoad = ByCompletion }) ]
            , paragraph [ Html.text "Nobody ranks a warm-up or a skill block. ", viewScore ByCompletion ]
            ]
        ]


viewFormatGroup : String -> List ( Definition, Format ) -> Html msg
viewFormatGroup title formats =
    Html.div [ Attr.class "flex flex-col gap-5" ]
        (Html.h3 [ Attr.class "text-xl font-bold" ] [ Html.text title ]
            :: List.map
                (\( definition, format ) ->
                    Html.div [ Attr.class "flex flex-col gap-2" ]
                        [ Drawing.viewPace format
                        , paragraph
                            [ viewLink (Route.Article (Article.idOf definition)) definition.title
                            , Html.text (". " ++ definition.summary ++ " ")
                            , viewScore (Score.measureFormat format)
                            ]
                        ]
                )
                formats
        )


viewScore : Measure -> Html msg
viewScore measure =
    Html.strong [ Attr.class "font-semibold text-on-field-score" ] [ Html.text ("Score: " ++ scoredBy measure ++ ".") ]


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


viewFromLibraryToResult : Html msg
viewFromLibraryToResult =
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
                                [ Html.h3 [ Attr.class "text-lg font-bold" ] [ viewLink (Route.Article (Article.idOf definition)) definition.title ]
                                , Html.p [] [ Html.text definition.summary ]
                                ]
                            ]
                    )
            )
        , paragraph
            [ Html.text "The clock moves through "
            , word Glossary.phase "phases"
            , Html.text ": get ready, work and rest. A "
            , word Glossary.cue "cue"
            , Html.text " is the sound at each change, and a "
            , word Glossary.split "split"
            , Html.text " is the time you worked on one round."
            ]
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


viewArticle : List Article -> Article -> Html msg
viewArticle all { definition, parts, picture } =
    let
        ( alternatives, others ) =
            List.partition (\{ quantity } -> quantity == Alternative) parts
    in
    Html.main_ []
        [ viewHero definition.title [ Html.p [ Attr.class "text-lg" ] [ Html.text definition.summary ] ]
        , Html.div [ Attr.class "mx-auto flex max-w-md flex-col gap-6 px-4 py-8" ]
            (List.map (\text -> paragraph [ Html.text text ]) definition.details
                ++ [ picture |> Maybe.map (Drawing.view >> viewPart "For example") |> Maybe.withDefault (Html.text "")
                   , viewUnlessEmpty "What it has" viewParts others
                   , viewUnlessEmpty "One of these" viewParts alternatives
                   , viewUnlessEmpty "Where it is used" viewLinks (List.filter (Article.mentions definition) all)
                   ]
            )
        ]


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


viewParts : List Part -> Html msg
viewParts =
    List.map
        (\{ name, quantity } ->
            case name of
                Defined definition ->
                    { title = definition.title ++ quantityName quantity, detail = definition.summary, href = Just (hrefOf definition) }

                Plain title ->
                    { title = title ++ quantityName quantity, detail = "", href = Nothing }
        )
        >> RowList.optionalLinks


hrefOf : Definition -> String
hrefOf definition =
    Route.toHref (Route.Article (Article.idOf definition))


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


viewFact : String -> List (Html msg) -> Html msg
viewFact title text =
    Html.div [ Attr.class "flex flex-col gap-1" ]
        [ Html.h3 [ Attr.class "text-lg font-bold" ] [ Html.text title ]
        , paragraph text
        ]


paragraph : List (Html msg) -> Html msg
paragraph =
    Html.p []


word : Word meaning -> String -> Html msg
word linked =
    viewLink (Route.Article (Article.idOf (Word.definition linked)))


viewLink : Route -> String -> Html msg
viewLink route text =
    Html.a [ Attr.href (Route.toHref route), Attr.class "font-semibold underline underline-offset-4" ] [ Html.text text ]
