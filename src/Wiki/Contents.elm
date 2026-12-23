module Wiki.Contents exposing (Contents, articles, links)

import Exercises.Equipment as Equipment
import Exercises.Exercise exposing (Exercise)
import Route exposing (Route)
import Wiki.Article as Article exposing (Article, Section)
import Wiki.Glossary as Glossary
import Wiki.Introduction exposing (Introduction)
import Wiki.Links as Links exposing (Links)
import Wiki.Word as Word


type alias Contents =
    { introduction : Introduction
    , sections : List Section
    , exercises : List Exercise
    }


articles : Contents -> List Article
articles { sections } =
    List.concatMap .articles sections


links : Contents -> Links Route
links contents =
    List.concat
        [ articles contents |> List.map (\{ definition } -> ( definition.title, Article.route definition ))
        , contents.exercises |> List.map (\{ id, name } -> ( name, Route.Exercise id ))
        , Equipment.all |> List.map (\equipment -> ( Equipment.name equipment, Article.route (Word.definition Glossary.equipment) ))
        , [ ( contents.introduction.withEveryKind.name, Route.Workout contents.introduction.withEveryKind.id ) ]
        ]
        |> Links.fromNames
