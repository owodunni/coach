module Wiki.Word exposing (Definition, Passage(..), Word, define, defineInPassages, definition, paragraphs)

import Preferences.Preference exposing (Preference)


{-| The type variable is the type in the code that the word stands for, or `Never` if it has none.
-}
type Word meaning
    = Word Definition


type alias Definition =
    { title : String
    , summary : String
    , details : List Passage
    }


{-| Paragraphs in a row. What is about a preference has its icon beside it, so that you know the button again.
-}
type Passage
    = General (List String)
    | About Preference (List String)


define : { title : String, summary : String, details : List String } -> Word meaning
define { title, summary, details } =
    Word { title = title, summary = summary, details = [ General details ] }


defineInPassages : Definition -> Word meaning
defineInPassages =
    Word


definition : Word meaning -> Definition
definition (Word defined) =
    defined


paragraphs : Passage -> List String
paragraphs passage =
    case passage of
        General texts ->
            texts

        About _ texts ->
            texts
