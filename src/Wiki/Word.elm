module Wiki.Word exposing (Definition, Word, define, definition)

{-| The type variable is the type in the code that the word stands for, or `Never` if it has none.
-}


type Word meaning
    = Word Definition


type alias Definition =
    { title : String
    , summary : String
    , details : List String
    }


define : Definition -> Word meaning
define =
    Word


definition : Word meaning -> Definition
definition (Word defined) =
    defined
