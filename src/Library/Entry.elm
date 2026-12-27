module Library.Entry exposing (Entry, Topic(..), all, from, search)

import Exercises.Exercise exposing (Exercise)
import Library.Own as Own
import Route exposing (Route)
import Wiki.Article as Article exposing (Article)
import Wiki.Contents as Contents exposing (Contents)


{-| What a search looks in is made once, as you search again with every letter.
-}
type alias Entry =
    { title : String
    , summary : String
    , topic : Topic
    , route : Route
    , searched : { title : String, summary : String }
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
        |> List.sortBy (.searched >> .title)


from : { title : String, summary : String, topic : Topic, route : Route } -> Entry
from { title, summary, topic, route } =
    { title = title
    , summary = summary
    , topic = topic
    , route = route
    , searched = { title = String.toLower title, summary = String.toLower summary }
    }


fromExercise : Exercise -> Entry
fromExercise ({ id, name, summary } as exercise) =
    from { title = name, summary = Own.sayWhenOwn exercise summary, topic = Exercise, route = Route.Exercise id }


fromArticle : Article -> Entry
fromArticle { definition } =
    from { title = definition.title, summary = definition.summary, topic = Word, route = Article.route definition }


{-| The entries with a match in their title come first. Otherwise they stay in order.
-}
search : String -> List Entry -> List Entry
search text entries =
    let
        wanted : String
        wanted =
            text |> String.trim |> String.toLower

        ( inTitle, others ) =
            List.partition (.searched >> .title >> String.contains wanted) entries
    in
    inTitle ++ List.filter (.searched >> .summary >> String.contains wanted) others
