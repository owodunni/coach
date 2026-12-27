module Remembered exposing (Remembered, notYet, refresh, value)

{-| What takes long to work out, together with what it was worked out from.
-}


type Remembered input output
    = Remembered (Maybe input) output


notYet : output -> Remembered input output
notYet =
    Remembered Nothing


{-| It always keeps the new input: values that are the same in memory take no time to compare, and a library that
was downloaded again is equal, but not the same.
-}
refresh : (input -> output) -> input -> Remembered input output -> Remembered input output
refresh workOut input (Remembered before output) =
    Remembered (Just input)
        (if before == Just input then
            output

         else
            workOut input
        )


value : Remembered input output -> output
value (Remembered _ output) =
    output
