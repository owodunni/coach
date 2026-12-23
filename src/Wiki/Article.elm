module Wiki.Article exposing (Article, Section, about, idOf, idea, mentions)

import Wiki.Parts as Parts exposing (Name(..), Part, Parts)
import Wiki.Word as Word exposing (Definition, Word)


type alias Article =
    { id : String
    , definition : Definition
    , parts : List Part
    }


type alias Section =
    { title : String
    , articles : List Article
    }


about : Word meaning -> Parts meaning -> Article
about word parts =
    { id = idOf (Word.definition word)
    , definition = Word.definition word
    , parts = Parts.list parts
    }


{-| For a word without a type. One that has a type must say what it is made of.
-}
idea : Word Never -> Article
idea word =
    { id = idOf (Word.definition word)
    , definition = Word.definition word
    , parts = []
    }


idOf : Definition -> String
idOf { title } =
    title |> String.toLower |> String.replace " " "-"


mentions : Definition -> Article -> Bool
mentions definition { parts } =
    List.any (\{ name } -> name == Defined definition) parts
