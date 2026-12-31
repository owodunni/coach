module Preferences.Explanation exposing (Explanation(..), Pressed, Seen, all, decoder, encode, forSubject, fromMark, isSeen, mark, none, see)

{-| What a star does, and avoiding, is explained once for each: the first time you choose an exercise, a block or a workout,
or star equipment.
-}

import Json.Decode as Decode exposing (Decoder)
import Json.Encode as Encode exposing (Value)
import List.Extra as List
import Preferences.Preference as Preference exposing (Subject)


type Explanation
    = OfExercise
    | OfBlock
    | OfWorkout
    | OfEquipment


{-| Its star or its circle was. The reason is there for what you can only star.
-}
type alias Pressed =
    { name : String, whyNeverAvoid : Maybe String }


type Seen
    = Seen (List Explanation)


all : List Explanation
all =
    [ OfExercise, OfBlock, OfWorkout, OfEquipment ]


none : Seen
none =
    Seen []


forSubject : Subject -> Explanation
forSubject =
    Preference.byKind { exercise = OfExercise, block = OfBlock, workout = OfWorkout }


isSeen : Explanation -> Seen -> Bool
isSeen explanation (Seen seen) =
    List.member explanation seen


see : Explanation -> Seen -> Seen
see explanation (Seen seen) =
    Seen (explanation :: List.filter ((/=) explanation) seen)


{-| For what is saved, and for the address.
-}
mark : Explanation -> String
mark explanation =
    case explanation of
        OfExercise ->
            "explain-exercise"

        OfBlock ->
            "explain-block"

        OfWorkout ->
            "explain-workout"

        OfEquipment ->
            "explain-equipment"


fromMark : String -> Maybe Explanation
fromMark text =
    List.find (mark >> (==) text) all


encode : Seen -> Value
encode (Seen seen) =
    Encode.list (mark >> Encode.string) seen


{-| Leaves out what a later version explains.
-}
decoder : Decoder Seen
decoder =
    Decode.list Decode.string |> Decode.map (List.filterMap fromMark >> Seen)
