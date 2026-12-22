module Exercises.Exercise exposing (Exercise)

import Exercises.Equipment exposing (Equipment)


type alias Exercise =
    { id : String
    , name : String
    , aliases : List String
    , equipment : List Equipment
    , summary : String
    , steps : List String
    }
