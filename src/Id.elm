module Id exposing (Article, ArticleId, Block, BlockId, Equipment, EquipmentId, Exercise, ExerciseId, Group, GroupId, Id, Workout, WorkoutId, fromString, toString)

{-| Says of what it is the id, so that the id of a block cannot be used for a workout. `Workouts.BlockId` and `Workouts.WorkoutId`
know what the ids that Coach makes are made of.
-}


type Id what
    = Id String


type Article
    = Article


type Block
    = Block


type Equipment
    = Equipment


type Exercise
    = Exercise


type Group
    = Group


type Workout
    = Workout


type alias ArticleId =
    Id Article


type alias BlockId =
    Id Block


type alias EquipmentId =
    Id Equipment


type alias ExerciseId =
    Id Exercise


type alias GroupId =
    Id Group


type alias WorkoutId =
    Id Workout


{-| Only for what comes from outside, such as an address or what was saved, and for the library the app comes with.
-}
fromString : String -> Id what
fromString =
    Id


toString : Id what -> String
toString (Id text) =
    text
