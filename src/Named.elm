module Named exposing (Named, from)

import Id exposing (Id)


{-| What is kept of something that can change or be deleted later: its name can still be shown.
-}
type alias Named what =
    { id : Id what, name : String }


from : { a | id : Id what, name : String } -> Named what
from { id, name } =
    { id = id, name = name }
