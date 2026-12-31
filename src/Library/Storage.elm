port module Library.Storage exposing (Saved, decodeSaved, downloads, failures, readDownload, saveChoices, saveExplained, saveFilter, saveHistory, saveLibrary, saveOwn, savePreferences, saveResults)

{-| `Library/storage.ts` is the other side of these ports.
-}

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


saveLibrary : Value -> Cmd msg
saveLibrary download =
    save { name = "library", content = download }


saveOwn : Own -> Cmd msg
saveOwn own =
    save { name = "own", content = Own.encode own }


saveChoices : Choices -> Cmd msg
saveChoices choices =
    save { name = "choices", content = Choices.encode choices }


saveHistory : History -> Cmd msg
saveHistory history =
    save { name = "history", content = History.encode history }


saveResults : Results -> Cmd msg
saveResults results =
    save { name = "results", content = Results.encode results }


saveFilter : SavedFilter -> Cmd msg
saveFilter filter =
    save { name = "filter", content = SavedFilter.encode filter }


savePreferences : Preferences -> Cmd msg
savePreferences preferences =
    save { name = "preferences", content = Preference.encode preferences }


saveExplained : Explanation.Seen -> Cmd msg
saveExplained seen =
    save { name = "explained", content = Explanation.encode seen }
