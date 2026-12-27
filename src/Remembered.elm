module Remembered exposing (Remembered, from, refresh, value)

{-| What takes long to work out, together with what it was worked out from. It is only worked out again
when that changes.
-}


type Remembered input output
    = Remembered input output


from : (input -> output) -> input -> Remembered input output
from workOut input =
    Remembered input (workOut input)


{-| Comparing takes no time while the parts of the input are the same values in memory, as in a model
that did not change.
-}
refresh : (input -> output) -> input -> Remembered input output -> Remembered input output
refresh workOut input ((Remembered before _) as remembered) =
    if input == before then
        remembered

    else
        from workOut input


value : Remembered input output -> output
value (Remembered _ output) =
    output
