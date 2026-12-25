module Workouts.SavedFilter exposing (SavedFilter, decoder, encode)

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
encodeFilter { time, equipment, company } =
    Encode.object
        [ ( "minutes"
          , case time of
                Minutes minutes ->
                    Encode.int minutes

                _ ->
                    Encode.null
          )
        , ( "minutesOrMore"
          , case time of
                MinutesOrMore minutes ->
                    Encode.int minutes

                _ ->
                    Encode.null
          )
        , ( "equipment", Encode.list Encode.string equipment )
        , ( "company", Encode.string (Workouts.Json.companyId company) )
        ]


decoder : Decoder SavedFilter
decoder =
    Decode.map2 SavedFilter
        (Decode.field "filter" (Decode.nullable filterDecoder))
        (Decode.field "favourites" (Decode.list Decode.string |> Decode.map Favourites.fromIds))


{-| Older versions of the app only know "minutes". They read `MinutesOrMore` as any time.
-}
timeDecoder : Decoder TimeLimit
timeDecoder =
    Decode.oneOf
        [ Decode.field "minutes" (Decode.map Minutes Decode.int)
        , Decode.field "minutesOrMore" (Decode.map MinutesOrMore Decode.int)
        , Decode.field "minutes" (Decode.null AnyTime)
        ]


filterDecoder : Decoder Filter
filterDecoder =
    Decode.map3 Filter
        timeDecoder
        (Decode.field "equipment" (Decode.list Decode.string))
        (Decode.field "company" Workouts.Json.companyDecoder)
