module Introduction.Step exposing (Step(..), after, all, first, fromId, questionNumber, questions, toId)

{-| What Coach says and asks on your first launch, one thing at a time.
-}

import List.Extra as List


type Step
    = Welcome
    | Time
    | Equipment
    | Exercises


all : List Step
all =
    [ Welcome, Time, Equipment, Exercises ]


questions : List Step
questions =
    List.filter (\step -> questionNumber step /= Nothing) all


first : Step
first =
    Welcome


after : Step -> Maybe Step
after step =
    case step of
        Welcome ->
            Just Time

        Time ->
            Just Equipment

        Equipment ->
            Just Exercises

        Exercises ->
            Nothing


questionNumber : Step -> Maybe Int
questionNumber step =
    case step of
        Welcome ->
            Nothing

        Time ->
            Just 1

        Equipment ->
            Just 2

        Exercises ->
            Just 3


toId : Step -> String
toId step =
    case step of
        Welcome ->
            "welcome"

        Time ->
            "time"

        Equipment ->
            "equipment"

        Exercises ->
            "exercises"


fromId : String -> Maybe Step
fromId id =
    List.find (toId >> (==) id) all
