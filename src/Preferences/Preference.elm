module Preferences.Preference exposing (Choosable, Chosen, Preference(..), Preferences, Subject, WhenTakenBack(..), avoided, byKind, chosenFor, decoder, encode, favourites, favouritesOnTop, forBlock, forExercise, forWorkout, none, nothing, toggle, whyNeverAvoid, whyNotChoose, whyNotDelete)

import Exercises.Json
import Id exposing (BlockId, ExerciseId, Id, WorkoutId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import List.Extra as List
import Workouts.BlockId as BlockId
import Workouts.WorkoutId as WorkoutId


type Preference
    = Favourite
    | Avoided


type Subject
    = Exercise ExerciseId
    | Block BlockId
    | Workout WorkoutId


{-| A subject has at most one.
-}
type Preferences
    = Preferences (List ( Subject, Preference ))


type alias Choosable =
    { subject : Subject, name : String }


{-| What the row in a list does, once you take back what you chose.
-}
type WhenTakenBack
    = Stays
    | Leaves


type alias Chosen =
    { exercises : List ExerciseId, blocks : List BlockId, workouts : List WorkoutId }


none : Preferences
none =
    Preferences []


nothing : Chosen
nothing =
    { exercises = [], blocks = [], workouts = [] }


forExercise : ExerciseId -> Subject
forExercise =
    Exercise


{-| With a substitute, it is still that block.
-}
forBlock : BlockId -> Subject
forBlock =
    BlockId.withoutSubstitutes >> Block


{-| It is for the workout without what Coach changed for today.
-}
forWorkout : WorkoutId -> Subject
forWorkout =
    WorkoutId.asSaved >> Workout


{-| Taking a choice back can always be done.
-}
whyNotChoose : Preference -> Subject -> Preferences -> Maybe String
whyNotChoose preference subject preferences =
    case ( preference, chosenFor subject preferences ) of
        ( Favourite, Just Avoided ) ->
            Just "You cannot star what you avoid. Stop avoiding it first."

        ( Favourite, Just Favourite ) ->
            Nothing

        ( Favourite, Nothing ) ->
            Nothing

        ( Avoided, Just Avoided ) ->
            Nothing

        ( Avoided, Just Favourite ) ->
            whyNeverAvoid subject |> Maybe.withDefault "You cannot avoid a favourite. Take the star away first." |> Just

        ( Avoided, Nothing ) ->
            whyNeverAvoid subject


{-| A composed workout only comes back when you star it, so there you avoid its blocks.
-}
whyNeverAvoid : Subject -> Maybe String
whyNeverAvoid subject =
    case subject of
        Exercise _ ->
            Nothing

        Block _ ->
            Nothing

        Workout id ->
            if WorkoutId.isComposed id then
                Just "You cannot avoid a composed workout. Avoid its blocks instead."

            else
                Nothing


whyNotDelete : Subject -> Preferences -> Maybe String
whyNotDelete subject preferences =
    case chosenFor subject preferences of
        Just Favourite ->
            Just "You cannot delete a favourite. Take the star away first."

        Just Avoided ->
            Nothing

        Nothing ->
            Nothing


byKind : { exercise : a, block : a, workout : a } -> Subject -> a
byKind { exercise, block, workout } subject =
    case subject of
        Exercise _ ->
            exercise

        Block _ ->
            block

        Workout _ ->
            workout


chosenFor : Subject -> Preferences -> Maybe Preference
chosenFor subject (Preferences preferences) =
    List.find (Tuple.first >> (==) subject) preferences |> Maybe.map Tuple.second


{-| Changes nothing when it cannot be chosen now.
-}
toggle : Subject -> Preference -> Preferences -> Preferences
toggle subject preference ((Preferences before) as preferences) =
    if whyNotChoose preference subject preferences /= Nothing then
        preferences

    else if chosenFor subject preferences == Just preference then
        Preferences (List.filter (Tuple.first >> (/=) subject) before)

    else
        Preferences (before ++ [ ( subject, preference ) ])


favourites : Preferences -> Chosen
favourites =
    with Favourite


avoided : Preferences -> Chosen
avoided =
    with Avoided


{-| Only above the whole list: a search or a chip already shows few, and there each comes once.
-}
favouritesOnTop : { search : String, among : Maybe Preference } -> (item -> Maybe Preference) -> List item -> Maybe (List item)
favouritesOnTop { search, among } toPreference items =
    if String.trim search == "" && among == Nothing then
        Just (List.filter (toPreference >> (==) (Just Favourite)) items)

    else
        Nothing


with : Preference -> Preferences -> Chosen
with preference (Preferences preferences) =
    let
        add : Subject -> Chosen -> Chosen
        add subject chosen =
            case subject of
                Exercise id ->
                    { chosen | exercises = id :: chosen.exercises }

                Block id ->
                    { chosen | blocks = id :: chosen.blocks }

                Workout id ->
                    { chosen | workouts = id :: chosen.workouts }
    in
    List.filter (Tuple.second >> (==) preference) preferences |> List.foldr (Tuple.first >> add) nothing


{-| The exercises are not in a field of their own, because at first there was nothing else. Each is an object, so that a later
version can add why you avoid it, and this one can still read that.
-}
encode : Preferences -> Value
encode preferences =
    let
        encodeChosen : (Chosen -> List (Id what)) -> List ( String, Value )
        encodeChosen toIds =
            [ ( "favourites", encodeIds (toIds (favourites preferences)) )
            , ( "avoided", encodeIds (toIds (avoided preferences)) )
            ]
    in
    Encode.object
        (encodeChosen .exercises
            ++ [ ( "blocks", Encode.object (encodeChosen .blocks) )
               , ( "workouts", Encode.object (encodeChosen .workouts) )
               ]
        )


encodeIds : List (Id what) -> Value
encodeIds =
    Encode.list (\id -> Encode.object [ ( "id", Exercises.Json.encodeId id ) ])


decoder : Decoder Preferences
decoder =
    Decode.map3 (\exercises blocks workouts -> Preferences (exercises ++ blocks ++ workouts))
        (decoderOf Exercise)
        (Exercises.Json.fieldOr [] "blocks" (decoderOf Block))
        (Exercises.Json.fieldOr [] "workouts" (decoderOf Workout))


{-| One that is in both is avoided, as a later version may keep the star of an exercise that an injury rules out.
-}
decoderOf : (Id what -> Subject) -> Decoder (List ( Subject, Preference ))
decoderOf toSubject =
    let
        subjects : Preference -> Decoder (List ( Subject, Preference ))
        subjects preference =
            Decode.list (Decode.field "id" Exercises.Json.idDecoder |> Decode.map (\id -> ( toSubject id, preference )))
    in
    Decode.map2 (\starred ruledOut -> ruledOut ++ List.filter (\( subject, _ ) -> not (List.any (Tuple.first >> (==) subject) ruledOut)) starred)
        (Decode.field "favourites" (subjects Favourite))
        (Decode.field "avoided" (subjects Avoided))
