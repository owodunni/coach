module Workouts.SavedFilter exposing (SavedFilter, decoder, encode)

import Exercises.Json
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import List.Extra as List
import Workouts.Favourites as Favourites exposing (Favourites)
import Workouts.Filter as Filter exposing (Filter, Setting(..), Time(..))
import Workouts.Json


type alias SavedFilter =
    { setting : Setting
    , favourites : Favourites
    }


encode : SavedFilter -> Value
encode { setting, favourites } =
    Encode.object
        [ ( "filter", Filter.whenOn setting |> Maybe.map encodeFilter |> Maybe.withDefault Encode.null )
        , ( "equipment", Encode.list Exercises.Json.encodeId (Filter.evenWhenOff setting).equipment )
        , ( "favourites", Encode.list Exercises.Json.encodeId (Favourites.ids favourites) )
        ]


{-| Older apps read one time, from "minutes" or "minutesOrMore", and cannot do without the first. They get the longest, or none
when you ask for any length.
-}
encodeFilter : Filter -> Value
encodeFilter ({ times, equipment, company, styles, kindsLeftOut } as filter) =
    Encode.object
        ([ ( "times", Encode.list (encodeTime >> Encode.object) times )
         , ( "equipment", Encode.list Exercises.Json.encodeId equipment )
         , ( "company", Encode.string (Workouts.Json.companyId company) )
         , ( "styles", Encode.list (Workouts.Json.styleId >> Encode.string) styles )
         , ( "kindsLeftOut", Encode.list (Workouts.Json.kindId >> Encode.string) kindsLeftOut )
         ]
            ++ (Filter.askedTimes filter |> List.last |> Maybe.map encodeTime |> Maybe.withDefault [ ( "minutes", Encode.null ) ])
        )


encodeTime : Time -> List ( String, Value )
encodeTime time =
    case time of
        UpTo minutes ->
            [ ( "minutes", Encode.int minutes ) ]

        HourOrMore ->
            [ ( "minutes", Encode.null ), ( "minutesOrMore", Encode.int 60 ) ]


decoder : Decoder SavedFilter
decoder =
    Decode.map2 SavedFilter
        settingDecoder
        (Decode.field "favourites" (Decode.list Exercises.Json.idDecoder |> Decode.map Favourites.fromIds))


settingDecoder : Decoder Setting
settingDecoder =
    Decode.map2 (\filter equipment -> filter |> Maybe.map On |> Maybe.withDefault (Off { equipment = equipment }))
        (Decode.field "filter" (Decode.nullable filterDecoder))
        (Exercises.Json.fieldOr [] "equipment" (Decode.list Exercises.Json.idDecoder))


{-| Older apps had at most one.
-}
timesDecoder : Decoder (List Time)
timesDecoder =
    Decode.oneOf
        [ Decode.field "times" (Decode.list timeDecoder)
        , Decode.map List.singleton timeDecoder
        , Decode.succeed []
        ]


{-| Older apps had "45+ min", which means the same as our "60+", and times that we no longer offer.
-}
timeDecoder : Decoder Time
timeDecoder =
    Decode.oneOf
        [ Decode.field "minutes" Decode.int |> Decode.map nearestLimit
        , Decode.field "minutesOrMore" Decode.int |> Decode.map (always HourOrMore)
        ]


nearestLimit : Int -> Time
nearestLimit minutes =
    Filter.limits |> List.sortBy (\limit -> abs (limit - minutes)) |> List.head |> Maybe.withDefault minutes |> UpTo


filterDecoder : Decoder Filter
filterDecoder =
    Decode.map5 Filter
        timesDecoder
        (Decode.field "equipment" (Decode.list Exercises.Json.idDecoder))
        (Decode.field "company" Workouts.Json.companyDecoder)
        (Exercises.Json.fieldOr [] "styles" (Decode.list Workouts.Json.styleDecoder))
        (Exercises.Json.fieldOr [] "kindsLeftOut" (Decode.list Workouts.Json.kindDecoder |> Decode.map (List.filter (\kind -> List.member kind Filter.offeredKinds))))
