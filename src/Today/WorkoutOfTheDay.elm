module Today.WorkoutOfTheDay exposing (choose, fitting)

import Date exposing (Date)
import NonEmpty exposing (NonEmpty)
import Workouts.Filter as Filter exposing (Filter)
import Workouts.Workout exposing (Workout)


{-| Before you set a filter, a workout fits when it needs neither equipment nor a partner.
-}
fitting : Maybe Filter -> List Workout -> List Workout
fitting filter =
    List.filter (Filter.matches (Maybe.withDefault Filter.init filter))


{-| Skipping one gives the next, and after the last one the first.
-}
choose : Date -> { skipped : Int } -> NonEmpty Workout -> Workout
choose date { skipped } =
    NonEmpty.getCycling (Date.toRataDie date + skipped)
