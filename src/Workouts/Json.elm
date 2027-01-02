module Workouts.Json exposing (blockDecoder, changeDecoder, companyDecoder, companyId, decoder, encode, encodeBlock, encodeChange, encodeVariant, kindDecoder, kindId, nonEmptyDecoder, ownDecoder, styleDecoder, styleId, variant)

{-| Blocks and workouts as they are saved and sent. A block names its exercises by their id, and a
workout its blocks.
-}

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Exercises.Video as Video
import Id
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Named
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (CappedRounds, Format(..), TimedRounds(..))
import Workouts.Attempt as Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Amounts, Load(..), Set, Target(..))
import Workouts.Style as Style exposing (Style)
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Original, Remix, Workout)


encode : Workout -> Value
encode workout =
    Encode.object
        [ ( "id", Exercises.Json.encodeId workout.id )
        , ( "name", Encode.string workout.name )
        , ( "blocks", encodeNonEmpty (.id >> Exercises.Json.encodeId) workout.blocks )
        , ( "video", Exercises.Json.encodeVideo workout.video )
        , ( "sources", Exercises.Json.encodeSources workout.sources )
        , ( "remix", Exercises.Json.encodeMaybe encodeRemix workout.remix )
        ]


encodeRemix : Remix -> Value
encodeRemix { original, changes } =
    Encode.object
        [ ( "original"
          , Encode.object
                [ ( "id", Exercises.Json.encodeId original.id )
                , ( "name", Encode.string original.name )
                , ( "blocks", Encode.list Exercises.Json.encodeNamed original.blocks )
                ]
          )
        , ( "changes", Encode.list (\( number, change ) -> Encode.object (( "block", Encode.int number ) :: encodeChange change)) changes )
        ]


encodeChange : ( Exercise, Change ) -> List ( String, Value )
encodeChange ( { id }, change ) =
    ( "exercise", Exercises.Json.encodeId id )
        :: (case change of
                Lighter ->
                    encodeScaling Attempt.lighter

                Scale how ->
                    encodeScaling how

                ScaleTo targets ->
                    [ ( "type", Encode.string "smallerTarget" ), ( "targets", Encode.list encodeTarget (NonEmpty.toList targets) ) ]

                SubstituteWith timesAsMuch substitute ->
                    [ ( "type", Encode.string "substitute" ), ( "substitute", Exercises.Json.encodeId substitute.id ), ( "timesAsMuch", Encode.float timesAsMuch ) ]
           )


encodeScaling : String -> List ( String, Value )
encodeScaling how =
    [ ( "type", Encode.string "scaling" ), ( "how", Encode.string how ) ]


encodeBlock : Block -> Value
encodeBlock block =
    Encode.object
        ([ ( "id", Exercises.Json.encodeId block.id )
         , ( "name", Encode.string block.name )
         , ( "kind", Encode.string (kindId block.kind) )
         , ( "style", Encode.string (styleId block.style) )
         , ( "company", Encode.string (companyId block.company) )
         , ( "prescription", encodePrescription block.prescription )
         , ( "pairings", Encode.list Exercises.Json.encodeId block.pairings )
         , ( "video", Exercises.Json.encodeVideo block.video )
         , ( "sources", Exercises.Json.encodeSources block.sources )
         ]
            ++ (block.goal |> Maybe.map (\goal -> [ ( "goal", Encode.string goal ) ]) |> Maybe.withDefault [])
        )


companyId : Company -> String
companyId company =
    case company of
        Solo ->
            "solo"

        WithPartner ->
            "withPartner"


styleId : Style -> String
styleId style =
    case style of
        Style.CrossFit ->
            "crossFit"

        Style.Hyrox ->
            "hyrox"

        Style.Tabata ->
            "tabata"

        Style.Hiit ->
            "hiit"

        Style.Flow ->
            "flow"

        Style.Calisthenics ->
            "calisthenics"

        Style.Yoga ->
            "yoga"


kindId : Kind -> String
kindId kind =
    case kind of
        WarmUp ->
            "warmUp"

        SkillBlock ->
            "skill"

        Main Strength ->
            "strength"

        Main Metcon ->
            "metcon"

        Main Flow ->
            "flow"

        CoolDown ->
            "coolDown"


encodePrescription : Prescription -> Value
encodePrescription { format, rounds } =
    Encode.object
        [ ( "format", encodeFormat format )
        , ( "rounds", encodeNonEmpty (Encode.list encodeSet) rounds )
        ]


{-| Apps from before a format could have several rests, or for time any, read only the others.
-}
encodeFormat : Format -> Value
encodeFormat format =
    case format of
        ForTime { rounds, rests, capSeconds } ->
            encodeVariant "forTime" [ ( "rounds", Encode.int rounds ), ( "rests", encodeNonEmpty Encode.int rests ), ( "capSeconds", Encode.int capSeconds ) ]

        Amrap { seconds } ->
            encodeVariant "amrap" [ ( "seconds", Encode.int seconds ) ]

        AmrapWithRest { times, workSeconds, restSeconds } ->
            encodeVariant "amrapWithRest" [ ( "times", Encode.int times ), ( "workSeconds", Encode.int workSeconds ), ( "restSeconds", Encode.int restSeconds ) ]

        OwnPace timedRounds { rounds, rests, capSeconds } ->
            encodeVariant "roundsWithRest"
                [ ( "clockEndsTimedRounds", Encode.bool (timedRounds == EndedByClock) )
                , ( "rounds", Encode.int rounds )
                , ( "restSeconds", Encode.int (Tuple.first rests) )
                , ( "rests", encodeNonEmpty Encode.int rests )
                , ( "capSeconds", Encode.int capSeconds )
                ]

        Emom { rounds, everySeconds } ->
            encodeVariant "emom" [ ( "rounds", Encode.int rounds ), ( "everySeconds", Encode.int everySeconds ) ]

        Intervals { rounds, workSeconds, restSeconds } ->
            encodeVariant "intervals" [ ( "rounds", Encode.int rounds ), ( "workSeconds", Encode.int workSeconds ), ( "restSeconds", Encode.int restSeconds ) ]

        FollowAlong { video, seconds, equipment, exercises } ->
            encodeVariant "followAlong"
                [ ( "video", Encode.string (Video.id video) )
                , ( "seconds", Encode.int seconds )
                , ( "equipment", Encode.list (.id >> Exercises.Json.encodeId) equipment )
                , ( "exercises", Encode.list (.id >> Exercises.Json.encodeId) exercises )
                ]


{-| Apps from before a set could have options read only the first, as its exercise.
-}
encodeSet : Set -> Value
encodeSet { target, smallerTarget, load, options, note } =
    let
        ( first, others ) =
            options
    in
    Encode.object
        ([ ( "target", encodeTarget target )
         , ( "load", Exercises.Json.encodeMaybe encodeLoad load )
         , ( "exercise", Exercises.Json.encodeId first.id )
         , ( "note", Exercises.Json.encodeMaybe Encode.string note )
         ]
            ++ (if List.isEmpty others then
                    []

                else
                    [ ( "otherOptions", Encode.list (.id >> Exercises.Json.encodeId) others ) ]
               )
            ++ (smallerTarget |> Maybe.map (\smaller -> [ ( "smallerTarget", encodeTarget smaller ) ]) |> Maybe.withDefault [])
        )


encodeTarget : Target -> Value
encodeTarget target =
    case target of
        Reps count ->
            encodeVariant "reps" [ ( "count", Encode.int count ) ]

        Meters distance ->
            encodeVariant "meters" (encodeAmounts distance)

        Calories count ->
            encodeVariant "calories" (encodeAmounts count)

        Seconds seconds ->
            encodeVariant "seconds" [ ( "count", Encode.int seconds ) ]

        AsManyAsYouCan ->
            encodeVariant "asManyAsYouCan" []


{-| Apps from before women could have an amount of their own read only the count.
-}
encodeAmounts : Amounts -> List ( String, Value )
encodeAmounts { men, women } =
    ( "count", Encode.int men )
        :: (if women == men then
                []

            else
                [ ( "women", Encode.int women ) ]
           )


encodeLoad : Load -> Value
encodeLoad load =
    case load of
        Kilograms { men, women } ->
            encodeVariant "kilograms" [ ( "men", Encode.float men ), ( "women", Encode.float women ) ]

        Heavy ->
            encodeVariant "heavy" []


encodeVariant : String -> List ( String, Value ) -> Value
encodeVariant name fields =
    Encode.object (( "type", Encode.string name ) :: fields)


encodeNonEmpty : (a -> Value) -> NonEmpty a -> Value
encodeNonEmpty encodeItem =
    NonEmpty.toList >> Encode.list encodeItem


decoder : List Block -> Decoder Workout
decoder blocks =
    decoderWith (blocksDecoder (Exercises.Json.known "block" blocks)) (Decode.succeed Nothing)


{-| Your own can be a remix, also of a composed workout that has a block with substitutes.
-}
ownDecoder : { library | exercises : List Exercise, blocks : List Block } -> Decoder Workout
ownDecoder library =
    let
        blocks : Decoder (NonEmpty Block)
        blocks =
            Exercises.Json.idDecoder
                |> Decode.andThen
                    (\id ->
                        WithSubstitutes.find id library
                            |> Maybe.map Decode.succeed
                            |> Maybe.withDefault (Decode.fail ("There is no block “" ++ Id.toString id ++ "”."))
                    )
                |> blocksDecoder
    in
    decoderWith blocks
        (blocks |> Decode.andThen (\found -> Exercises.Json.fieldOr Nothing "remix" (Decode.nullable (remixDecoder library.exercises found))))


blocksDecoder : Decoder Block -> Decoder (NonEmpty Block)
blocksDecoder block =
    Decode.field "blocks" (Decode.list block |> Decode.andThen arrangedDecoder)


decoderWith : Decoder (NonEmpty Block) -> Decoder (Maybe Remix) -> Decoder Workout
decoderWith blocks remix =
    Decode.map6 Workout
        (Decode.field "id" Exercises.Json.idDecoder)
        (Decode.field "name" Exercises.Json.nameDecoder)
        blocks
        Exercises.Json.videoDecoder
        Exercises.Json.sourcesDecoder
        remix


{-| Older apps did not save the blocks of the original: a remix always had the same ones.
-}
remixDecoder : List Exercise -> NonEmpty Block -> Decoder Remix
remixDecoder exercises blocks =
    let
        exercise : Decoder Exercise
        exercise =
            Exercises.Json.known "exercise" exercises

        -- Older apps saved each smaller target only once.
        withAllTargets : Int -> ( Exercise, Change ) -> ( Int, ( Exercise, Change ) )
        withAllTargets number change =
            ( number
            , NonEmpty.toList blocks
                |> List.drop number
                |> List.head
                |> Maybe.andThen (Attempt.start (always Nothing) [ change ] >> .changes >> List.head)
                |> Maybe.withDefault change
            )
    in
    Decode.map2 Remix
        (Decode.field "original"
            (Decode.map3 Original
                (Decode.field "id" Exercises.Json.idDecoder)
                (Decode.field "name" Decode.string)
                (Exercises.Json.fieldOr (NonEmpty.toList blocks |> List.map Named.from)
                    "blocks"
                    (Decode.list Exercises.Json.namedDecoder)
                )
            )
        )
        (Decode.field "changes"
            (Decode.list
                (Decode.map2 withAllTargets
                    (Decode.field "block" Decode.int)
                    (Decode.map2 Tuple.pair (Decode.field "exercise" exercise) (changeDecoder exercise))
                )
            )
        )


changeDecoder : Decoder Exercise -> Decoder Change
changeDecoder exercise =
    variant "change"
        [ ( "scaling", Decode.map Attempt.scaling (Decode.field "how" Decode.string) )
        , ( "smallerTarget", Decode.map ScaleTo (Decode.field "targets" (nonEmptyDecoder targetDecoder)) )
        , ( "substitute", Decode.map2 SubstituteWith (Decode.field "timesAsMuch" Decode.float) (Decode.field "substitute" exercise) )
        ]


arrangedDecoder : List Block -> Decoder (NonEmpty Block)
arrangedDecoder blocks =
    case Workout.arrange blocks of
        Ok arranged ->
            Decode.succeed arranged

        Err problem ->
            Decode.fail problem


{-| Blocks from before there were styles are CrossFit.
-}
blockDecoder : Decoder Equipment -> List Exercise -> Decoder Block
blockDecoder equipment exercises =
    Decode.map7 Block
        (Decode.field "id" Exercises.Json.idDecoder)
        (Decode.field "name" Exercises.Json.nameDecoder)
        (Decode.field "kind" kindDecoder)
        (Exercises.Json.fieldOr Style.CrossFit "style" styleDecoder)
        (Decode.field "company" companyDecoder)
        (Decode.field "prescription" (prescriptionDecoder equipment exercises))
        (Exercises.Json.fieldOr Nothing "goal" (Decode.nullable Decode.string))
        |> Decode.map2 (|>) (Decode.field "pairings" (Decode.list Exercises.Json.idDecoder))
        |> Decode.map2 (|>) Exercises.Json.videoDecoder
        |> Decode.map2 (|>) Exercises.Json.sourcesDecoder
        |> Decode.andThen
            (\block ->
                if (block.kind == Main Flow) == Style.isForFlows block.style then
                    Decode.succeed block

                else
                    Decode.fail "A flow has the style “flow” or “yoga”, and nothing else has those."
            )


styleDecoder : Decoder Style
styleDecoder =
    Exercises.Json.oneOf "style" styleId Style.all


companyDecoder : Decoder Company
companyDecoder =
    Exercises.Json.oneOf "company" companyId Block.allCompanies


kindDecoder : Decoder Kind
kindDecoder =
    Exercises.Json.oneOf "kind" kindId Block.allKinds


prescriptionDecoder : Decoder Equipment -> List Exercise -> Decoder Prescription
prescriptionDecoder equipment exercises =
    Decode.map2 Prescription
        (Decode.field "format" (formatDecoder equipment exercises))
        (Decode.field "rounds" (nonEmptyDecoder (Decode.list (setDecoder exercises))))
        |> Decode.andThen
            (\prescription ->
                if Prescription.withoutStrayRest prescription == Just prescription then
                    Decode.succeed prescription

                else
                    Decode.fail "Expecting sets in every round. Only an EMOM can have rest rounds, beside those with sets."
            )


{-| The first follow-alongs did not say their exercises.
-}
formatDecoder : Decoder Equipment -> List Exercise -> Decoder Format
formatDecoder equipment exercises =
    variant "format"
        [ ( "forTime", Decode.map ForTime (cappedRounds Format.noRest) )
        , ( "amrap", Decode.map (\seconds -> Amrap { seconds = seconds }) (secondsIn "seconds") )
        , ( "amrapWithRest"
          , Decode.map3 (\times workSeconds restSeconds -> AmrapWithRest { times = times, workSeconds = workSeconds, restSeconds = restSeconds })
                (Decode.field "times" (fromTo 2 Format.highestRoundCount))
                (secondsIn "workSeconds")
                (secondsIn "restSeconds")
          )
        , ( "roundsWithRest", Decode.field "restSeconds" restDecoder |> Decode.andThen (\seconds -> Decode.map2 OwnPace timedRoundsDecoder (cappedRounds ( seconds, [] ))) )
        , ( "emom", Decode.map2 (\rounds everySeconds -> Emom { rounds = rounds, everySeconds = everySeconds }) roundCount (secondsIn "everySeconds") )
        , ( "intervals"
          , Decode.map3 (\rounds workSeconds restSeconds -> Intervals { rounds = rounds, workSeconds = workSeconds, restSeconds = restSeconds })
                roundCount
                (secondsIn "workSeconds")
                (secondsIn "restSeconds")
          )
        , ( "followAlong"
          , Decode.map4 (\video seconds needed shown -> FollowAlong { video = video, seconds = seconds, equipment = needed, exercises = Distinct.byId shown })
                (Decode.field "video" Exercises.Json.videoIdDecoder)
                (secondsIn "seconds")
                (Decode.field "equipment" (Decode.list equipment))
                (Exercises.Json.fieldOr [] "exercises" (Decode.list (Exercises.Json.known "exercise" exercises)))
          )
        ]


{-| Before the clock could end them, the athlete always did.
-}
timedRoundsDecoder : Decoder TimedRounds
timedRoundsDecoder =
    Exercises.Json.fieldOr EndedByAthlete
        "clockEndsTimedRounds"
        (Decode.bool
            |> Decode.map
                (\byClock ->
                    if byClock then
                        EndedByClock

                    else
                        EndedByAthlete
                )
        )


cappedRounds : Format.Rests -> Decoder CappedRounds
cappedRounds withoutRests =
    Decode.map3 CappedRounds
        roundCount
        (Exercises.Json.fieldOr withoutRests "rests" (nonEmptyDecoder restDecoder))
        (secondsIn "capSeconds")


restDecoder : Decoder Int
restDecoder =
    fromTo 0 longestSeconds


setDecoder : List Exercise -> Decoder Set
setDecoder exercises =
    let
        option : Decoder Exercise
        option =
            Exercises.Json.known "exercise" exercises
    in
    Decode.map5 Set
        (Decode.field "target" targetDecoder)
        (Exercises.Json.fieldOr Nothing "smallerTarget" (Decode.nullable targetDecoder))
        (Decode.field "load" (Decode.nullable loadDecoder))
        (Decode.map2 (\first others -> ( first, List.filter ((/=) first) others |> Distinct.byId ))
            (Decode.field "exercise" option)
            (Exercises.Json.fieldOr [] "otherOptions" (Decode.list option))
        )
        (Decode.field "note" (Decode.nullable Decode.string))


targetDecoder : Decoder Target
targetDecoder =
    variant "target"
        [ ( "reps", Decode.map Reps amount )
        , ( "meters", Decode.map Meters amounts )
        , ( "calories", Decode.map Calories amounts )
        , ( "seconds", Decode.map Seconds amount )
        , ( "asManyAsYouCan", Decode.succeed AsManyAsYouCan )
        ]


loadDecoder : Decoder Load
loadDecoder =
    variant "load"
        [ ( "kilograms", Decode.map2 (\men women -> Kilograms { men = men, women = women }) (Decode.field "men" kilograms) (Decode.field "women" kilograms) )
        , ( "heavy", Decode.succeed Heavy )
        ]


{-| Reads what `encodeVariant` wrote.
-}
variant : String -> List ( String, Decoder a ) -> Decoder a
variant what decoders =
    Decode.field "type" (Exercises.Json.oneOf what Tuple.first decoders) |> Decode.andThen Tuple.second


amount : Decoder Int
amount =
    Decode.field "count" (from1To Set.highestAmount)


amounts : Decoder Amounts
amounts =
    amount |> Decode.andThen (\men -> Decode.map (Amounts men) (Exercises.Json.fieldOr men "women" (from1To Set.highestAmount)))


roundCount : Decoder Int
roundCount =
    Decode.field "rounds" (from1To Format.highestRoundCount)


secondsIn : String -> Decoder Int
secondsIn field =
    Decode.field field (from1To longestSeconds)


from1To : Int -> Decoder Int
from1To =
    fromTo 1


longestSeconds : Int
longestSeconds =
    4 * 60 * 60


fromTo : Int -> Int -> Decoder Int
fromTo lowest highest =
    Decode.int
        |> Decode.andThen
            (\number ->
                if number >= lowest && number <= highest then
                    Decode.succeed number

                else
                    Decode.fail ("Expecting a number from " ++ String.fromInt lowest ++ " to " ++ String.fromInt highest ++ ".")
            )


{-| In half kilos: the smallest plates are 1.25 kg, and there is one on each side.
-}
kilograms : Decoder Float
kilograms =
    Decode.float
        |> Decode.andThen
            (\number ->
                if number >= 1 && number <= 500 && toFloat (round (number * 2)) == number * 2 then
                    Decode.succeed number

                else
                    Decode.fail "Expecting a load from 1 to 500 kg, in whole or half kilos."
            )


nonEmptyDecoder : Decoder a -> Decoder (NonEmpty a)
nonEmptyDecoder item =
    Decode.list item
        |> Decode.andThen (NonEmpty.fromList >> Maybe.map Decode.succeed >> Maybe.withDefault (Decode.fail "Expecting at least one."))
