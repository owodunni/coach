module Library.Available exposing (Available, Deletable, choosable, deletable, from, isGone, withDownloaded, withOwn, withStarred)

{-| The library with your own and the composed workouts that you starred, and what the lists and the links make of them.
-}

import Id exposing (ExerciseId, Id, WorkoutId)
import Library.Collection as Collection exposing (Collection)
import Library.Entry as Entry exposing (Entry)
import Library.Own as Own exposing (Own)
import Preferences.Preference as Preference exposing (Choosable, Preferences)
import Route exposing (Route)
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Links exposing (Links)
import Workouts.Listed as Listed exposing (Listed)
import Workouts.WorkoutId as WorkoutId


{-| Your own exercises stay out of the wiki: one called “Rest” would take over a word of it.
-}
type alias Available =
    { downloaded : Collection
    , own : Maybe Own
    , starred : List WorkoutId
    , collection : Collection
    , listed : List Listed
    , entries : List Entry
    , wiki : Contents
    , links : Links Route
    }


from : { downloaded : Collection, own : Maybe Own, preferences : Preferences, wiki : Contents } -> Available
from { downloaded, own, preferences, wiki } =
    fromStarred { downloaded = downloaded, own = own, starred = starredComposed preferences, wiki = wiki }


fromStarred : { downloaded : Collection, own : Maybe Own, starred : List WorkoutId, wiki : Contents } -> Available
fromStarred { downloaded, own, starred, wiki } =
    let
        contents : Contents
        contents =
            { wiki | equipment = downloaded.equipment, exercises = downloaded.exercises }

        collection : Collection
        collection =
            together own starred downloaded
    in
    { downloaded = downloaded
    , own = own
    , starred = starred
    , collection = collection
    , listed = List.map Listed.from collection.workouts
    , entries = Entry.all collection.exercises contents
    , wiki = contents
    , links = Contents.links contents
    }


withDownloaded : Collection -> Available -> Available
withDownloaded downloaded { own, starred, wiki } =
    fromStarred { downloaded = downloaded, own = own, starred = starred, wiki = wiki }


withOwn : Own -> Available -> Available
withOwn own available =
    putTogether { available | own = Just own }


{-| Most stars change nothing here.
-}
withStarred : Preferences -> Available -> Available
withStarred preferences available =
    let
        starred : List WorkoutId
        starred =
            starredComposed preferences
    in
    if starred == available.starred then
        available

    else
        putTogether { available | starred = starred }


putTogether : Available -> Available
putTogether ({ downloaded, own, starred, wiki } as available) =
    let
        collection : Collection
        collection =
            together own starred downloaded
    in
    { available
        | collection = collection
        , listed = List.map Listed.from collection.workouts
        , entries = Entry.all collection.exercises wiki
    }


starredComposed : Preferences -> List WorkoutId
starredComposed =
    Preference.favourites >> .workouts >> List.filter WorkoutId.isComposed


together : Maybe Own -> List WorkoutId -> Collection -> Collection
together own starred library =
    own
        |> Maybe.map (\found -> Collection.withOwn (Own.read (Collection.known library) found) library)
        |> Maybe.withDefault library
        |> Collection.withComposed starred


{-| Something of your own that you deleted.
-}
isGone : Available -> Route -> Bool
isGone { own, collection } route =
    let
        isMissing : (Id what -> Collection -> Maybe a) -> Id what -> Bool
        isMissing find id =
            own /= Nothing && Own.isOwn id && find id collection == Nothing
    in
    case Route.item route of
        Just (Route.AWorkout id) ->
            isMissing Collection.findWorkout id

        Just (Route.AnExerciseIn { workout, exercise }) ->
            isMissing Collection.findWorkout workout || isMissing Collection.findExercise exercise

        Just (Route.ABlock id) ->
            isMissing Collection.findBlock id

        Just (Route.AnExercise id) ->
            isMissing Collection.findExercise id

        Nothing ->
            False


{-| What a screen is about, when that can be a favourite or avoided.
-}
choosable : Collection -> Route -> Maybe Choosable
choosable collection route =
    let
        exercise : ExerciseId -> Maybe Choosable
        exercise id =
            Collection.findExercise id collection |> Maybe.map (.name >> Choosable (Preference.forExercise id))
    in
    case Route.item route of
        Just (Route.AWorkout id) ->
            Collection.findWorkout id collection |> Maybe.map (.name >> Choosable (Preference.forWorkout id))

        Just (Route.ABlock id) ->
            Collection.findBlock id collection |> Maybe.map (.name >> Choosable (Preference.forBlock id))

        Just (Route.AnExercise id) ->
            exercise id

        Just (Route.AnExerciseIn place) ->
            exercise place.exercise

        Nothing ->
            Nothing


type alias Deletable =
    { name : String, usedBy : List String, remove : Own -> Own, list : Route }


deletable : Collection -> Route -> Maybe Deletable
deletable collection route =
    let
        ifOwn : Id what -> Maybe Deletable -> Maybe Deletable
        ifOwn id found =
            if Own.isOwn id then
                found

            else
                Nothing
    in
    case Route.item route of
        Just (Route.AWorkout id) ->
            Collection.findWorkout id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = [], remove = Own.removeWorkout (WorkoutId.asSaved id), list = Route.Workouts })
                |> ifOwn (WorkoutId.asSaved id)

        Just (Route.ABlock id) ->
            Collection.findBlock id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.blockUsers id collection |> List.map .name, remove = Own.removeBlock id, list = Route.Blocks })
                |> ifOwn id

        Just (Route.AnExercise id) ->
            Collection.findExercise id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.exerciseUsers id collection, remove = Own.removeExercise id, list = Route.Library })
                |> ifOwn id

        Just (Route.AnExerciseIn _) ->
            Nothing

        Nothing ->
            Nothing
