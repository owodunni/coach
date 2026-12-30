module Exercises.Preference exposing (Preference(..), Preferences, all, avoided, chosenFor, decoder, encode, favourites, none, toggle)

import Exercises.Json
import Id exposing (ExerciseId)
import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import List.Extra as List


type Preference
    = Favourite
    | Avoided


{-| An exercise has at most one.
-}
type Preferences
    = Preferences (List ( ExerciseId, Preference ))


none : Preferences
none =
    Preferences []


all : List Preference
all =
    [ Favourite, Avoided ]


chosenFor : ExerciseId -> Preferences -> Maybe Preference
chosenFor id (Preferences preferences) =
    List.find (Tuple.first >> (==) id) preferences |> Maybe.map Tuple.second


toggle : ExerciseId -> Preference -> Preferences -> Preferences
toggle id preference ((Preferences before) as preferences) =
    let
        others : List ( ExerciseId, Preference )
        others =
            List.filter (Tuple.first >> (/=) id) before
    in
    Preferences
        (if chosenFor id preferences == Just preference then
            others

         else
            others ++ [ ( id, preference ) ]
        )


favourites : Preferences -> List ExerciseId
favourites =
    with Favourite


avoided : Preferences -> List ExerciseId
avoided =
    with Avoided


with : Preference -> Preferences -> List ExerciseId
with preference (Preferences preferences) =
    List.filter (Tuple.second >> (==) preference) preferences |> List.map Tuple.first


{-| Each exercise is an object, so that a later version can add why you avoid it, and this one can still read that.
-}
encode : Preferences -> Value
encode preferences =
    let
        encodeExercises : List ExerciseId -> Value
        encodeExercises =
            Encode.list (\id -> Encode.object [ ( "id", Exercises.Json.encodeId id ) ])
    in
    Encode.object
        [ ( "favourites", encodeExercises (favourites preferences) )
        , ( "avoided", encodeExercises (avoided preferences) )
        ]


{-| One that is in both is avoided, as a later version may keep the star of an exercise that an injury rules out.
-}
decoder : Decoder Preferences
decoder =
    let
        exercisesDecoder : Preference -> Decoder (List ( ExerciseId, Preference ))
        exercisesDecoder preference =
            Decode.list (Decode.field "id" Exercises.Json.idDecoder |> Decode.map (\id -> ( id, preference )))
    in
    Decode.map2 (\starred ruledOut -> Preferences (ruledOut ++ List.filter (\( id, _ ) -> not (List.any (Tuple.first >> (==) id) ruledOut)) starred))
        (Decode.field "favourites" (exercisesDecoder Favourite))
        (Decode.field "avoided" (exercisesDecoder Avoided))
