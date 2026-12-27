module Workouts.SavedFilter exposing (SavedFilter, decoder, encode)

import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter exposing (Filter, TimeLimit(..))
import Workouts.Json


type alias SavedFilter =
    { filter : Maybe Filter
    , favourites : Favourites
    }


encode : SavedFilter -> Value
encode { filter, favourites } =
    Encode.object
        [ ( "filter", filter |> Maybe.map encodeFilter |> Maybe.withDefault Encode.null )
        , ( "favourites", Encode.list Encode.string (Favourites.ids favourites) )
        ]


encodeFilter : Filter -> Value
encodeFilter { time, equipment, company, styles } =
    ( "equipment", Encode.list Encode.string equipment )
        :: ( "company", Encode.string (Workouts.Json.companyId company) )
        :: ( "styles", Encode.list (Workouts.Json.styleId >> Encode.string) styles )
        :: encodeTime time
        |> Encode.object


{-| Older apps cannot read a filter without "minutes".
-}
encodeTime : Maybe TimeLimit -> List ( String, Value )
encodeTime time =
    case time of
        Nothing ->
            [ ( "minutes", Encode.null ) ]

        Just (Minutes minutes) ->
            [ ( "minutes", Encode.int minutes ) ]

        Just (MinutesOrMore minutes) ->
            [ ( "minutes", Encode.null ), ( "minutesOrMore", Encode.int minutes ) ]


decoder : Decoder SavedFilter
decoder =
    Decode.map2 SavedFilter
        (Decode.field "filter" (Decode.nullable filterDecoder))
        (Decode.field "favourites" (Decode.list Decode.string |> Decode.map Favourites.fromIds))


timeDecoder : Decoder TimeLimit
timeDecoder =
    Decode.oneOf
        [ Decode.field "minutes" (Decode.map Minutes Decode.int)
        , Decode.field "minutesOrMore" (Decode.map MinutesOrMore Decode.int)
        ]


filterDecoder : Decoder Filter
filterDecoder =
    Decode.map4 Filter
        (Decode.maybe timeDecoder)
        (Decode.field "equipment" (Decode.list Decode.string))
        (Decode.field "company" Workouts.Json.companyDecoder)
        (Exercises.Json.fieldOr [] "styles" (Decode.list Workouts.Json.styleDecoder))
