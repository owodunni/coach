module Library.Available exposing (Available, Deletable, deletable, from, isGone, withDownloaded, withOwn)

{-| The library with your own in it, and what the lists and the links make of them.
-}

import Id exposing (Id)
import Library.Collection as Collection exposing (Collection)
import Library.Entry as Entry exposing (Entry)
import Library.Own as Own exposing (Own)
import Route exposing (Route)
import Wiki.Contents as Contents exposing (Contents)
import Wiki.Links exposing (Links)
import Workouts.Listed as Listed exposing (Listed)
import Workouts.WarmedUp as WarmedUp


{-| Your own exercises stay out of the wiki: one called “Rest” would take over a word of it.
-}
type alias Available =
    { downloaded : Collection
    , own : Maybe Own
    , collection : Collection
    , listed : List Listed
    , entries : List Entry
    , wiki : Contents
    , links : Links Route
    }


from : { downloaded : Collection, own : Maybe Own, wiki : Contents } -> Available
from { downloaded, own, wiki } =
    let
        contents : Contents
        contents =
            { wiki | equipment = downloaded.equipment, exercises = downloaded.exercises }

        collection : Collection
        collection =
            together own downloaded
    in
    { downloaded = downloaded
    , own = own
    , collection = collection
    , listed = List.map Listed.from collection.workouts
    , entries = Entry.all collection.exercises contents
    , wiki = contents
    , links = Contents.links contents
    }


withDownloaded : Collection -> Available -> Available
withDownloaded downloaded { own, wiki } =
    from { downloaded = downloaded, own = own, wiki = wiki }


withOwn : Own -> Available -> Available
withOwn own available =
    let
        collection : Collection
        collection =
            together (Just own) available.downloaded
    in
    { available
        | own = Just own
        , collection = collection
        , listed = List.map Listed.from collection.workouts
        , entries = Entry.all collection.exercises available.wiki
    }


together : Maybe Own -> Collection -> Collection
together own library =
    own
        |> Maybe.map (\found -> Collection.withOwn (Own.read (Collection.known library) found) library)
        |> Maybe.withDefault library


{-| Something of your own that you deleted.
-}
isGone : Available -> Route -> Bool
isGone { own, collection } route =
    let
        isMissing : (Id what -> Collection -> Maybe a) -> Id what -> Bool
        isMissing find id =
            own /= Nothing && Own.isOwn id && find id collection == Nothing
    in
    case route of
        Route.Workout id ->
            isMissing Collection.findWorkout id

        Route.WorkoutExercise { workout, exercise } ->
            isMissing Collection.findWorkout workout || isMissing Collection.findExercise exercise

        Route.Block id ->
            isMissing Collection.findBlock id

        Route.Exercise id ->
            isMissing Collection.findExercise id

        Route.Today ->
            False

        Route.Workouts ->
            False

        Route.Blocks ->
            False

        Route.Library ->
            False

        Route.Timer ->
            False

        Route.Wiki ->
            False

        Route.Article _ ->
            False

        Route.Clock ->
            False

        Route.Settings ->
            False

        Route.Equipment ->
            False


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
    case route of
        Route.Workout id ->
            Collection.findWorkout id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = [], remove = Own.removeWorkout (WarmedUp.idWithout id), list = Route.Workouts })
                |> ifOwn (WarmedUp.idWithout id)

        Route.Block id ->
            Collection.findBlock id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.blockUsers id collection |> List.map .name, remove = Own.removeBlock id, list = Route.Blocks })
                |> ifOwn id

        Route.Exercise id ->
            Collection.findExercise id collection
                |> Maybe.map (\{ name } -> { name = name, usedBy = Collection.exerciseUsers id collection, remove = Own.removeExercise id, list = Route.Library })
                |> ifOwn id

        Route.Today ->
            Nothing

        Route.Workouts ->
            Nothing

        Route.WorkoutExercise _ ->
            Nothing

        Route.Blocks ->
            Nothing

        Route.Library ->
            Nothing

        Route.Timer ->
            Nothing

        Route.Wiki ->
            Nothing

        Route.Article _ ->
            Nothing

        Route.Clock ->
            Nothing

        Route.Settings ->
            Nothing

        Route.Equipment ->
            Nothing
