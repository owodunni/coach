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
                AnyTime ->
                    Encode.null

                Minutes minutes ->
                    Encode.int minutes
          )
        , ( "equipment", Encode.list Encode.string equipment )
        , ( "company", Encode.string (Workouts.Json.companyId company) )
        ]


decoder : Decoder SavedFilter
decoder =
    Decode.map2 SavedFilter
        (Decode.field "filter" (Decode.nullable filterDecoder))
        (Decode.field "favourites" (Decode.list Decode.string |> Decode.map Favourites.fromIds))


filterDecoder : Decoder Filter
filterDecoder =
    Decode.map3 Filter
        (Decode.field "minutes" (Decode.nullable Decode.int |> Decode.map (Maybe.map Minutes >> Maybe.withDefault AnyTime)))
        (Decode.field "equipment" (Decode.list Decode.string))
        (Decode.field "company" Workouts.Json.companyDecoder)
