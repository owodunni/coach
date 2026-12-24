module Workouts.Json exposing (blockDecoder, companyDecoder, companyId, decoder, encode, encodeBlock)

{-| Blocks and workouts as they are saved and sent. A block names its exercises by their id, and a
workout its blocks.
-}

import Exercises.Exercise exposing (Exercise)
import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import NonEmpty exposing (NonEmpty)
import Timer.Format as Format exposing (Format(..))
import Workouts.Block exposing (Block, Company(..), Kind(..), MainKind(..))
import Workouts.Prescription exposing (Prescription)
import Workouts.Set exposing (Amounts, Load(..), Set, Target(..))
import Workouts.Workout as Workout exposing (Workout)


encode : Workout -> Value
encode workout =
    Encode.object
        [ ( "id", Encode.string workout.id )
        , ( "name", Encode.string workout.name )
        , ( "blocks", encodeNonEmpty (.id >> Encode.string) workout.blocks )
        ]


encodeBlock : Block -> Value
encodeBlock block =
    Encode.object
        [ ( "id", Encode.string block.id )
        , ( "name", Encode.string block.name )
        , ( "kind", Encode.string (kindId block.kind) )
        , ( "company", Encode.string (companyId block.company) )
        , ( "prescription", encodePrescription block.prescription )
        , ( "pairings", Encode.list Encode.string block.pairings )
        ]


companyId : Company -> String
companyId company =
    case company of
        Solo ->
            "solo"

        WithPartner ->
            "withPartner"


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


encodePrescription : Prescription -> Value
encodePrescription { format, rounds } =
    Encode.object
        [ ( "format", encodeFormat format )
        , ( "rounds", encodeNonEmpty (encodeNonEmpty encodeSet) rounds )
        ]


encodeFormat : Format -> Value
encodeFormat format =
    case format of
        ForTime { rounds, capSeconds } ->
            encodeVariant "forTime" [ ( "rounds", Encode.int rounds ), ( "capSeconds", Encode.int capSeconds ) ]

        Amrap { seconds } ->
            encodeVariant "amrap" [ ( "seconds", Encode.int seconds ) ]

        RoundsWithRest { rounds, restSeconds, capSeconds } ->
            encodeVariant "roundsWithRest" [ ( "rounds", Encode.int rounds ), ( "restSeconds", Encode.int restSeconds ), ( "capSeconds", Encode.int capSeconds ) ]

        Emom { rounds, everySeconds } ->
            encodeVariant "emom" [ ( "rounds", Encode.int rounds ), ( "everySeconds", Encode.int everySeconds ) ]

        Intervals { rounds, workSeconds, restSeconds } ->
            encodeVariant "intervals" [ ( "rounds", Encode.int rounds ), ( "workSeconds", Encode.int workSeconds ), ( "restSeconds", Encode.int restSeconds ) ]


{-| Apps from before a set could have options read only the first, as its exercise.
-}
encodeSet : Set -> Value
encodeSet { target, load, options, note } =
    let
        ( first, others ) =
            options
    in
    Encode.object
        ([ ( "target", encodeTarget target )
         , ( "load", encodeMaybe encodeLoad load )
         , ( "exercise", Encode.string first.id )
         , ( "note", encodeMaybe Encode.string note )
         ]
            ++ (if List.isEmpty others then
                    []

                else
                    [ ( "otherOptions", Encode.list (.id >> Encode.string) others ) ]
               )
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


encodeMaybe : (a -> Value) -> Maybe a -> Value
encodeMaybe encodeItem =
    Maybe.map encodeItem >> Maybe.withDefault Encode.null


encodeNonEmpty : (a -> Value) -> NonEmpty a -> Value
encodeNonEmpty encodeItem =
    NonEmpty.toList >> Encode.list encodeItem


decoder : List Block -> Decoder Workout
decoder blocks =
    Decode.map3 Workout
        (Decode.field "id" Decode.string)
        (Decode.field "name" Exercises.Json.nameDecoder)
        (Decode.field "blocks" (Decode.list (Exercises.Json.oneOf "block" .id blocks) |> Decode.andThen arrangedDecoder))


arrangedDecoder : List Block -> Decoder (NonEmpty Block)
arrangedDecoder blocks =
    case Workout.arrange blocks of
        Ok arranged ->
            Decode.succeed arranged

        Err problem ->
            Decode.fail problem


blockDecoder : List Exercise -> Decoder Block
blockDecoder exercises =
    Decode.map6 Block
        (Decode.field "id" Decode.string)
        (Decode.field "name" Exercises.Json.nameDecoder)
        (Decode.field "kind" kindDecoder)
        (Decode.field "company" companyDecoder)
        (Decode.field "prescription" (prescriptionDecoder exercises))
        (Decode.field "pairings" (Decode.list Decode.string))


companyDecoder : Decoder Company
companyDecoder =
    Exercises.Json.oneOf "company" companyId [ Solo, WithPartner ]


kindDecoder : Decoder Kind
kindDecoder =
    Exercises.Json.oneOf "kind" kindId [ WarmUp, SkillBlock, Main Strength, Main Metcon ]


prescriptionDecoder : List Exercise -> Decoder Prescription
prescriptionDecoder exercises =
    Decode.map2 Prescription
        (Decode.field "format" formatDecoder)
        (Decode.field "rounds" (nonEmptyDecoder (nonEmptyDecoder (setDecoder exercises))))


formatDecoder : Decoder Format
formatDecoder =
    named "format"
        (Decode.field "type" Decode.string)
        (\format ->
            case format of
                "forTime" ->
                    Just (Decode.map2 (\rounds capSeconds -> ForTime { rounds = rounds, capSeconds = capSeconds }) roundCount (secondsIn "capSeconds"))

                "amrap" ->
                    Just (Decode.map (\seconds -> Amrap { seconds = seconds }) (secondsIn "seconds"))

                "roundsWithRest" ->
                    Just (Decode.map3 (\rounds restSeconds capSeconds -> RoundsWithRest { rounds = rounds, restSeconds = restSeconds, capSeconds = capSeconds }) roundCount (secondsIn "restSeconds") (secondsIn "capSeconds"))

                "emom" ->
                    Just (Decode.map2 (\rounds everySeconds -> Emom { rounds = rounds, everySeconds = everySeconds }) roundCount (secondsIn "everySeconds"))

                "intervals" ->
                    Just (Decode.map3 (\rounds workSeconds restSeconds -> Intervals { rounds = rounds, workSeconds = workSeconds, restSeconds = restSeconds }) roundCount (secondsIn "workSeconds") (secondsIn "restSeconds"))

                _ ->
                    Nothing
        )


setDecoder : List Exercise -> Decoder Set
setDecoder exercises =
    Decode.map4 Set
        (Decode.field "target" targetDecoder)
        (Decode.field "load" (Decode.nullable loadDecoder))
        (Decode.map2 (\first others -> ( first, Maybe.withDefault [] others ))
            (Decode.field "exercise" (Exercises.Json.oneOf "exercise" .id exercises))
            (optionalField "otherOptions" (Decode.field "otherOptions" (Decode.list (Exercises.Json.oneOf "exercise" .id exercises))))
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
    amountIn "count"


amounts : Decoder Amounts
amounts =
    Decode.map2 (\men women -> { men = men, women = Maybe.withDefault men women })
        amount
        (optionalField "women" (amountIn "women"))


amountIn : String -> Decoder Int
amountIn field =
    Decode.field field (from1To 10000)


{-| Not there is fine, but there and wrong is not.
-}
optionalField : String -> Decoder a -> Decoder (Maybe a)
optionalField field decodeField =
    Decode.maybe (Decode.field field Decode.value)
        |> Decode.andThen
            (\found ->
                if found == Nothing then
                    Decode.succeed Nothing

                else
                    Decode.map Just decodeField
            )


roundCount : Decoder Int
roundCount =
    Decode.field "rounds" (from1To Format.highestRoundCount)


secondsIn : String -> Decoder Int
secondsIn field =
    Decode.field field (from1To (4 * 60 * 60))


from1To : Int -> Decoder Int
from1To highest =
    Decode.int
        |> Decode.andThen
            (\number ->
                if number >= 1 && number <= highest then
                    Decode.succeed number

                else
                    Decode.fail ("Expecting a number from 1 to " ++ String.fromInt highest ++ ".")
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
