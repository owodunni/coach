module Workouts.Json exposing (blockDecoder, changeDecoder, companyDecoder, companyId, decoder, encode, encodeBlock, encodeChange, encodeVariant, named, nonEmptyDecoder, ownDecoder, styleDecoder, styleId)

{-| Blocks and workouts as they are saved and sent. A block names its exercises by their id, and a
workout its blocks.
-}

import Distinct
import Exercises.Equipment exposing (Equipment)
import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Exercises.Video as Video
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (CappedRounds, Format(..))
import Workouts.Attempt exposing (Change(..))
import Workouts.Block as Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Prescription as Prescription exposing (Prescription)
import Workouts.Set as Set exposing (Amounts, Load(..), Set, Target(..))
import Workouts.Style as Style exposing (Style)
import Workouts.WithSubstitutes as WithSubstitutes
import Workouts.Workout as Workout exposing (Named, Original, Remix, Workout)


encode : Workout -> Value
encode workout =
    Encode.object
        [ ( "id", Encode.string workout.id )
        , ( "name", Encode.string workout.name )
        , ( "blocks", encodeNonEmpty (.id >> Encode.string) workout.blocks )
        , ( "video", Exercises.Json.encodeVideo workout.video )
        , ( "sources", Exercises.Json.encodeSources workout.sources )
        , ( "remix", Exercises.Json.encodeMaybe encodeRemix workout.remix )
        ]


encodeRemix : Remix -> Value
encodeRemix { original, changes } =
    Encode.object
        [ ( "original", Encode.object [ ( "id", Encode.string original.id ), ( "name", Encode.string original.name ), ( "blocks", Encode.list (\{ id, name } -> Encode.object [ ( "id", Encode.string id ), ( "name", Encode.string name ) ]) original.blocks ) ] )
        , ( "changes", Encode.list (\( number, change ) -> Encode.object (( "block", Encode.int number ) :: encodeChange change)) changes )
        ]


encodeChange : ( Exercise, Change ) -> List ( String, Value )
encodeChange ( { id }, change ) =
    ( "exercise", Encode.string id )
        :: (case change of
                Scale how ->
                    [ ( "type", Encode.string "scaling" ), ( "how", Encode.string how ) ]

                ScaleTo targets ->
                    [ ( "type", Encode.string "smallerTarget" ), ( "targets", Encode.list encodeTarget (NonEmpty.toList targets) ) ]

                SubstituteWith timesAsMuch substitute ->
                    [ ( "type", Encode.string "substitute" ), ( "substitute", Encode.string substitute.id ), ( "timesAsMuch", Encode.float timesAsMuch ) ]
           )


encodeBlock : Block -> Value
encodeBlock block =
    Encode.object
        ([ ( "id", Encode.string block.id )
         , ( "name", Encode.string block.name )
         , ( "kind", Encode.string (kindId block.kind) )
         , ( "style", Encode.string (styleId block.style) )
         , ( "company", Encode.string (companyId block.company) )
         , ( "prescription", encodePrescription block.prescription )
         , ( "pairings", Encode.list Encode.string block.pairings )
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

        OwnPace { rounds, rests, capSeconds } ->
            encodeVariant "roundsWithRest"
                [ ( "rounds", Encode.int rounds )
                , ( "restSeconds", Encode.int (Tuple.first rests) )
                , ( "rests", encodeNonEmpty Encode.int rests )
                , ( "capSeconds", Encode.int capSeconds )
                ]

        Emom { rounds, everySeconds } ->
            encodeVariant "emom" [ ( "rounds", Encode.int rounds ), ( "everySeconds", Encode.int everySeconds ) ]

        Intervals { rounds, workSeconds, restSeconds } ->
            encodeVariant "intervals" [ ( "rounds", Encode.int rounds ), ( "workSeconds", Encode.int workSeconds ), ( "restSeconds", Encode.int restSeconds ) ]

        FollowAlong { video, seconds, equipment } ->
            encodeVariant "followAlong" [ ( "video", Encode.string (Video.id video) ), ( "seconds", Encode.int seconds ), ( "equipment", Encode.list (.id >> Encode.string) equipment ) ]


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
         , ( "exercise", Encode.string first.id )
         , ( "note", Exercises.Json.encodeMaybe Encode.string note )
         ]
            ++ (if List.isEmpty others then
                    []

                else
                    [ ( "otherOptions", Encode.list (.id >> Encode.string) others ) ]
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
encodeVariant variant fields =
    Encode.object (( "type", Encode.string variant ) :: fields)


encodeNonEmpty : (a -> Value) -> NonEmpty a -> Value
encodeNonEmpty encodeItem =
    NonEmpty.toList >> Encode.list encodeItem


decoder : List Block -> Decoder Workout
decoder blocks =
    decoderWith (blocksDecoder (Exercises.Json.oneOf "block" .id blocks)) (Decode.succeed Nothing)


{-| Your own can be a remix, also of a composed workout that has a block with substitutes.
-}
ownDecoder : { library | exercises : List Exercise, blocks : List Block } -> Decoder Workout
ownDecoder library =
    let
        blocks : Decoder (NonEmpty Block)
        blocks =
            Decode.string
                |> Decode.andThen (\id -> WithSubstitutes.find id library |> Maybe.map Decode.succeed |> Maybe.withDefault (Decode.fail ("There is no block “" ++ id ++ "”.")))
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
        (Decode.field "id" Decode.string)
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
            Exercises.Json.oneOf "exercise" .id exercises
    in
    Decode.map2 Remix
        (Decode.field "original"
            (Decode.map3 Original
                (Decode.field "id" Decode.string)
                (Decode.field "name" Decode.string)
                (Exercises.Json.fieldOr (NonEmpty.toList blocks |> List.map Workout.named)
                    "blocks"
                    (Decode.list (Decode.map2 Named (Decode.field "id" Decode.string) (Decode.field "name" Decode.string)))
                )
            )
        )
        (Decode.field "changes"
            (Decode.list
                (Decode.map2 Tuple.pair
                    (Decode.field "block" Decode.int)
                    (Decode.map2 Tuple.pair (Decode.field "exercise" exercise) (changeDecoder exercise))
                )
            )
        )


changeDecoder : Decoder Exercise -> Decoder Change
changeDecoder exercise =
    named "change"
        (Decode.field "type" Decode.string)
        (\change ->
            case change of
                "scaling" ->
                    Just (Decode.map Scale (Decode.field "how" Decode.string))

                "smallerTarget" ->
                    Just (Decode.map ScaleTo (Decode.field "targets" (nonEmptyDecoder targetDecoder)))

                "substitute" ->
                    Just (Decode.map2 SubstituteWith (Decode.field "timesAsMuch" Decode.float) (Decode.field "substitute" exercise))

                _ ->
                    Nothing
        )


arrangedDecoder : List Block -> Decoder (NonEmpty Block)
arrangedDecoder blocks =
    case Workout.arrange blocks of
        Ok arranged ->
            Decode.succeed arranged

        Err problem ->
            Decode.fail problem


{-| Only a flow has the style flow. Blocks from before there were styles are CrossFit.
-}
blockDecoder : Decoder Equipment -> List Exercise -> Decoder Block
blockDecoder equipment exercises =
    Decode.map7 Block
        (Decode.field "id" Decode.string)
        (Decode.field "name" Exercises.Json.nameDecoder)
        (Decode.field "kind" kindDecoder)
        (Exercises.Json.fieldOr Style.CrossFit "style" styleDecoder)
        (Decode.field "company" companyDecoder)
        (Decode.field "prescription" (prescriptionDecoder equipment exercises))
        (Exercises.Json.fieldOr Nothing "goal" (Decode.nullable Decode.string))
        |> Decode.map2 (|>) (Decode.field "pairings" (Decode.list Decode.string))
        |> Decode.map2 (|>) Exercises.Json.videoDecoder
        |> Decode.map2 (|>) Exercises.Json.sourcesDecoder
        |> Decode.andThen
            (\block ->
                if (block.kind == Main Flow) == (block.style == Style.Flow) then
                    Decode.succeed block

                else
                    Decode.fail "A flow has the style “flow”, and nothing else has it."
            )


styleDecoder : Decoder Style
styleDecoder =
    Exercises.Json.oneOf "style" styleId Style.all


companyDecoder : Decoder Company
companyDecoder =
    Exercises.Json.oneOf "company" companyId [ Solo, WithPartner ]


kindDecoder : Decoder Kind
kindDecoder =
    Exercises.Json.oneOf "kind" kindId Block.kinds


prescriptionDecoder : Decoder Equipment -> List Exercise -> Decoder Prescription
prescriptionDecoder equipment exercises =
    Decode.map2 Prescription
        (Decode.field "format" (formatDecoder equipment))
        (Decode.field "rounds" (nonEmptyDecoder (Decode.list (setDecoder exercises))))
        |> Decode.andThen
            (\prescription ->
                if Prescription.withoutStrayRest prescription == Just prescription then
                    Decode.succeed prescription

                else
                    Decode.fail "Expecting sets in every round. Only an EMOM can have rest rounds, beside those with sets."
            )


formatDecoder : Decoder Equipment -> Decoder Format
formatDecoder equipment =
    named "format"
        (Decode.field "type" Decode.string)
        (\format ->
            case format of
                "forTime" ->
                    Just (Decode.map ForTime (cappedRounds Format.noRest))

                "amrap" ->
                    Just (Decode.map (\seconds -> Amrap { seconds = seconds }) (secondsIn "seconds"))

                "roundsWithRest" ->
                    Just (Decode.field "restSeconds" restDecoder |> Decode.andThen (\seconds -> Decode.map OwnPace (cappedRounds ( seconds, [] ))))

                "emom" ->
                    Just (Decode.map2 (\rounds everySeconds -> Emom { rounds = rounds, everySeconds = everySeconds }) roundCount (secondsIn "everySeconds"))

                "intervals" ->
                    Just (Decode.map3 (\rounds workSeconds restSeconds -> Intervals { rounds = rounds, workSeconds = workSeconds, restSeconds = restSeconds }) roundCount (secondsIn "workSeconds") (secondsIn "restSeconds"))

                "followAlong" ->
                    Just (Decode.map3 (\video seconds needed -> FollowAlong { video = video, seconds = seconds, equipment = needed }) (Decode.field "video" Exercises.Json.videoIdDecoder) (secondsIn "seconds") (Decode.field "equipment" (Decode.list equipment)))

                _ ->
                    Nothing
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
            Exercises.Json.oneOf "exercise" .id exercises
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
    named "target"
        (Decode.field "type" Decode.string)
        (\target ->
            case target of
                "reps" ->
                    Just (Decode.map Reps amount)

                "meters" ->
                    Just (Decode.map Meters amounts)

                "calories" ->
                    Just (Decode.map Calories amounts)

                "seconds" ->
                    Just (Decode.map Seconds amount)

                "asManyAsYouCan" ->
                    Just (Decode.succeed AsManyAsYouCan)

                _ ->
                    Nothing
        )


loadDecoder : Decoder Load
loadDecoder =
    named "load"
        (Decode.field "type" Decode.string)
        (\load ->
            case load of
                "kilograms" ->
                    Just (Decode.map2 (\men women -> Kilograms { men = men, women = women }) (Decode.field "men" kilograms) (Decode.field "women" kilograms))

                "heavy" ->
                    Just (Decode.succeed Heavy)

                _ ->
                    Nothing
        )


named : String -> Decoder String -> (String -> Maybe (Decoder a)) -> Decoder a
named what nameDecoder toDecoder =
    nameDecoder
        |> Decode.andThen
            (\name -> toDecoder name |> Maybe.withDefault (Decode.fail ("There is no " ++ what ++ " “" ++ name ++ "”.")))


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
