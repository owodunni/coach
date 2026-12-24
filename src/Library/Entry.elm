module Library.Entry exposing (Entry, Topic(..), all, search)

import Exercises.Exercise as Exercise
import Route exposing (Route)
import Wiki.Article as Article exposing (Article)
import Wiki.Contents as Contents exposing (Contents)


type alias Entry =
    { title : String
    , summary : String
    , topic : Topic
    , route : Route
    }


type Topic
    = Exercise
    | Word


all : Contents -> List Entry
all contents =
    List.map fromExercise contents.exercises
        ++ List.map fromArticle (Contents.articles contents)
        |> List.sortBy (.title >> String.toLower)


fromExercise : Exercise.Exercise -> Entry
fromExercise { id, name, summary } =
    { title = name, summary = summary, topic = Exercise, route = Route.Exercise id }


fromArticle : Article -> Entry
fromArticle { definition } =
    { title = definition.title, summary = definition.summary, topic = Word, route = Article.route definition }


{-| The entries with a match in their title come first. Otherwise they stay in order.
-}
search : String -> List Entry -> List Entry
search query entries =
    let
        matches : String -> Bool
        matches text =
            String.contains (query |> String.trim |> String.toLower) (String.toLower text)

        ( inTitle, others ) =
            List.partition (.title >> matches) entries
    in
    inTitle ++ List.filter (.summary >> matches) others
