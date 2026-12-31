module Workouts.NameAfterChanges exposing (replaceIn, with)

{-| What a block or a workout is called once some of it is changed.
-}

import Exercises.Exercise exposing (Exercise)
import List.Extra as List
import Sentence


{-| Puts each substitute in the place of its exercise, where the name lists that. The others are not in the name.
-}
replaceIn :
    String
    -> List { replaced | exercise : Exercise, substitute : Exercise }
    -> { name : String, inName : List { replaced | exercise : Exercise, substitute : Exercise }, others : List { replaced | exercise : Exercise, substitute : Exercise } }
replaceIn name replaced =
    let
        items : List String
        items =
            List.foldl (String.split >> List.concatMap) [ name ] separators

        ( inName, others ) =
            List.partition (\{ exercise } -> List.any (isPluralOf exercise) items) replaced

        replaceItem : String -> String
        replaceItem item =
            case List.find (\{ exercise } -> isPluralOf exercise item) inName of
                Just { substitute } ->
                    if String.startsWith item name then
                        Sentence.capitalized (String.toLower substitute.name)

                    else
                        String.toLower substitute.name

                Nothing ->
                    item
    in
    { name = List.foldr (\separator replace -> String.split separator >> List.map replace >> String.join separator) replaceItem separators name
    , inName = inName
    , others = others
    }


{-| The first one has the second in it.
-}
separators : List String
separators =
    [ ", then ", ", ", " and " ]


{-| “Run” can be a verb, as in “Sit up and run, twice”.
-}
isPluralOf : Exercise -> String -> Bool
isPluralOf { name } item =
    String.endsWith "s" name && String.toLower name == String.toLower item


with : List String -> String -> String
with changes name =
    let
        joint : String
        joint =
            if String.contains " with " name then
                ", "

            else
                " with "
    in
    case List.reverse changes of
        [] ->
            name

        [ only ] ->
            name ++ joint ++ only

        final :: others ->
            name ++ joint ++ String.join ", " (List.reverse others) ++ " and " ++ final
