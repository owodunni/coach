module Library.Entry exposing (Entry, Topic(..), all, search)

import Exercises.Exercise exposing (Exercise)
import Library.Own as Own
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


{-| The exercises can be more than those the wiki knows: your own are among them.
-}
all : List Exercise -> Contents -> List Entry
all exercises contents =
    List.map fromExercise exercises
        ++ List.map fromArticle (Contents.articles contents)
        |> List.sortBy (.title >> String.toLower)


fromExercise : Exercise -> Entry
fromExercise ({ id, name, summary } as exercise) =
    { title = name, summary = Own.sayWhenOwn exercise summary, topic = Exercise, route = Route.Exercise id }


fromArticle : Article -> Entry
fromArticle { definition } =
    { title = definition.title, summary = definition.summary, topic = Word, route = Article.route definition }


{-| The entries with a match in their title come first. Otherwise they stay in order.
-}
search : String -> List Entry -> List Entry
search text entries =
    let
        matches : String -> Bool
        matches =
            String.toLower >> String.contains (text |> String.trim |> String.toLower)

        ( inTitle, others ) =
            List.partition (.title >> matches) entries
    in
    inTitle ++ List.filter (.summary >> matches) others
