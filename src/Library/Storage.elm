port module Library.Storage exposing (Saved, Unsaved, decodeSaved, downloads, failures, isFirstLaunch, nothingUnsaved, readDownload, saveChoices, saveExplained, saveFilter, saveHistory, saveLibrary, saveOwn, savePreferences, saveResults, write)

{-| `Library/storage.ts` is the other side of these ports.
-}

import Dict exposing (Dict)
import Exercises.Equipment exposing (Equipment)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode exposing (Value)
import Library.Collection exposing (Collection)
import Library.Download as Download
import Library.Own as Own exposing (Own)
import Preferences.Explanation as Explanation
import Preferences.Preference as Preference exposing (Preferences)
import Today.Choices as Choices exposing (Choices)
import Today.History as History exposing (History)
import Workouts.Results as Results exposing (Results)
import Workouts.SavedFilter as SavedFilter exposing (SavedFilter)


{-| What was saved before. Your own, the history and the results are missing when they are there but cannot be read: then
nothing may be saved over them.
-}
type alias Saved =
    { library : Maybe Collection
    , own : Maybe Own
    , choices : Maybe Choices
    , history : Maybe History
    , results : Maybe Results
    , filter : Maybe SavedFilter
    , preferences : Maybe Preferences
    , explained : Maybe Explanation.Seen
    }


{-| The last version of each. Commands have no order, so two that save the same can leave the older one.
-}
type Unsaved
    = Unsaved (Dict String Value)


port save : { name : String, content : Value } -> Cmd msg


port libraryDownloads : (Value -> msg) -> Sub msg


port saveFailures : (() -> msg) -> Sub msg


decodeSaved : List Equipment -> Value -> Saved
decodeSaved builtInEquipment saved =
    { library = field "library" Decode.value saved |> Maybe.andThen (readDownload builtInEquipment)
    , own = field "own" Own.decoder saved
    , choices = field "choices" Choices.decoder saved
    , history = field "history" History.decoder saved
    , results = field "results" Results.decoder saved
    , filter = field "filter" SavedFilter.decoder saved
    , preferences = field "preferences" Preference.decoder saved
    , explained = field "explained" Explanation.decoder saved
    }


{-| Opening Today saves what it picked, so whoever saw it once has something here. The library does not count, as it is downloaded
at once. Without storage, or when your own, the history or the results cannot be read, it is not the first, or it would be every time.
-}
isFirstLaunch : Saved -> Bool
isFirstLaunch { own, choices, history, results, filter, preferences, explained } =
    (own == Just Own.none)
        && (choices == Nothing)
        && (history == Just History.none)
        && (results == Just Results.none)
        && (filter == Nothing)
        && (preferences == Nothing)
        && (explained == Nothing)


field : String -> Decoder a -> Value -> Maybe a
field name decoder =
    Decode.decodeValue (Decode.field name decoder) >> Result.toMaybe


{-| Nothing for a library without any workout that this app can read: the one it has is better.
-}
readDownload : List Equipment -> Value -> Maybe Collection
readDownload builtInEquipment download =
    field "library" Decode.value download
        |> Maybe.andThen (Download.read builtInEquipment >> Result.toMaybe)
        |> Maybe.map .collection
        |> Maybe.andThen
            (\collection ->
                if List.isEmpty collection.workouts then
                    Nothing

                else
                    Just collection
            )


downloads : (Value -> msg) -> Sub msg
downloads =
    libraryDownloads


failures : msg -> Sub msg
failures msg =
    saveFailures (\() -> msg)


nothingUnsaved : Unsaved
nothingUnsaved =
    Unsaved Dict.empty


write : Unsaved -> Cmd msg
write (Unsaved contents) =
    Dict.toList contents
        |> List.map (\( name, content ) -> save { name = name, content = content })
        |> Cmd.batch


put : String -> Value -> Unsaved -> Unsaved
put name content (Unsaved contents) =
    Unsaved (Dict.insert name content contents)


saveLibrary : Value -> Unsaved -> Unsaved
saveLibrary download =
    put "library" download


saveOwn : Own -> Unsaved -> Unsaved
saveOwn own =
    put "own" (Own.encode own)


saveChoices : Choices -> Unsaved -> Unsaved
saveChoices choices =
    put "choices" (Choices.encode choices)


saveHistory : History -> Unsaved -> Unsaved
saveHistory history =
    put "history" (History.encode history)


saveResults : Results -> Unsaved -> Unsaved
saveResults results =
    put "results" (Results.encode results)


saveFilter : SavedFilter -> Unsaved -> Unsaved
saveFilter filter =
    put "filter" (SavedFilter.encode filter)


savePreferences : Preferences -> Unsaved -> Unsaved
savePreferences preferences =
    put "preferences" (Preference.encode preferences)


saveExplained : Explanation.Seen -> Unsaved -> Unsaved
saveExplained seen =
    put "explained" (Explanation.encode seen)
