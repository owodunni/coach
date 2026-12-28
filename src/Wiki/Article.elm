module Wiki.Article exposing (Article, Section, about, idOf, idea, mentions, route, withPicture)

import Id exposing (ArticleId)
import Route exposing (Route)
import Wiki.Parts as Parts exposing (Name(..), Part, Parts)
import Wiki.Picture exposing (Picture)
import Wiki.Word as Word exposing (Definition, Word)


type alias Article =
    { id : ArticleId
    , definition : Definition
    , parts : List Part
    , picture : Maybe Picture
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
    , picture = Nothing
    }


{-| For a word without a type. One that has a type must say what it is made of.
-}
idea : Word Never -> Article
idea word =
    { id = idOf (Word.definition word)
    , definition = Word.definition word
    , parts = []
    , picture = Nothing
    }


withPicture : Picture -> Article -> Article
withPicture picture article =
    { article | picture = Just picture }


idOf : Definition -> ArticleId
idOf { title } =
    title |> String.toLower |> String.replace " " "-" |> Id.fromString


route : Definition -> Route
route =
    idOf >> Route.Article


mentions : Definition -> Article -> Bool
mentions definition { parts } =
    List.any (\{ name } -> name == Defined definition) parts
