module Exercises.Exercise exposing (Exercise)

import Exercises.Equipment exposing (Equipment)


type alias Exercise =
    { id : String
    , name : String
    , equipment : List Equipment
    , summary : String
    , steps : List String
    }
