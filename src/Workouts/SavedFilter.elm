module Workouts.SavedFilter exposing (SavedFilter, decoder, encode)

import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter, Setting(..))
import Workouts.Json


type alias SavedFilter =
    { setting : Setting
    , favourites : Favourites
    }


encode : SavedFilter -> Value
encode { setting, favourites } =
    Encode.object
        [ ( "filter", Filter.whenOn setting |> Maybe.map encodeFilter |> Maybe.withDefault Encode.null )
        , ( "equipment", Encode.list Encode.string (Filter.evenWhenOff setting).equipment )
        , ( "favourites", Encode.list Encode.string (Favourites.ids favourites) )
        ]


{-| Older apps cannot read a filter without "minutes".
-}
encodeFilter : Filter -> Value
encodeFilter { time, equipment, company, styles } =
    Encode.object
        [ ( "minutes", time |> Maybe.map Encode.int |> Maybe.withDefault Encode.null )
        , ( "equipment", Encode.list Encode.string equipment )
        , ( "company", Encode.string (Workouts.Json.companyId company) )
        , ( "styles", Encode.list (Workouts.Json.styleId >> Encode.string) styles )
        ]


decoder : Decoder SavedFilter
decoder =
    Decode.map2 SavedFilter
        settingDecoder
        (Decode.field "favourites" (Decode.list Decode.string |> Decode.map Favourites.fromIds))


settingDecoder : Decoder Setting
settingDecoder =
    Decode.map2 (\filter equipment -> filter |> Maybe.map On |> Maybe.withDefault (Off { equipment = equipment }))
        (Decode.field "filter" (Decode.nullable filterDecoder))
        (Exercises.Json.fieldOr [] "equipment" (Decode.list Decode.string))


{-| Older apps had "45+ min", which they saved as "minutesOrMore", and times that we no longer offer.
-}
minutesDecoder : Decoder Int
minutesDecoder =
    Decode.oneOf [ Decode.field "minutes" Decode.int, Decode.field "minutesOrMore" Decode.int ]
        |> Decode.map nearestTime


nearestTime : Int -> Int
nearestTime minutes =
    Filter.times |> List.sortBy (\time -> abs (time - minutes)) |> List.head |> Maybe.withDefault minutes


filterDecoder : Decoder Filter
filterDecoder =
    Decode.map4 Filter
        (Decode.maybe minutesDecoder)
        (Decode.field "equipment" (Decode.list Decode.string))
        (Decode.field "company" Workouts.Json.companyDecoder)
        (Exercises.Json.fieldOr [] "styles" (Decode.list Workouts.Json.styleDecoder))
