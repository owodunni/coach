module Wiki.Parts exposing (Fields, Name(..), Part, Parts, Quantity(..), anyNumber, anyOf, both, called, endOneOf, endRecord, field, inWords, knownAs, list, madeWith, notShown, numberOf, one, oneOf, oneOrMore, optional, or, record, secondsOf, with)

{-| Says what a type is made of, in such a way that it only compiles while it is true.

A record needs one `field` for each of its own, in order, with its name and type:

    record BlockResult
        |> field .attempt (one Glossary.attempt)
        |> field .score (one Glossary.score)
        |> endRecord

Anything else is `madeWith` its constructor, and needs one `with` for every argument:

    madeWith Skill |> with (one Glossary.exercise)

A custom type is `oneOf` its variants. The `case` must cover them all, and needs one
`or` for each:

    oneOf
        (\rx scaled rating ->
            case rating of
                Rx ->
                    rx

                Scaled ->
                    scaled
        )
        |> or (one Glossary.rx)
        |> or (one Glossary.scaled)
        |> endOneOf

-}

import NonEmpty exposing (NonEmpty)
import Wiki.Word as Word exposing (Definition, Word)


type Parts whole
    = Parts (List Part)


type Fields record rest
    = Fields (List Part)


type alias Part =
    { name : Name
    , quantity : Quantity
    }


type Name
    = Defined Definition
    | Plain String


type Quantity
    = One
    | Optional
    | OneOrMore
    | AnyNumber
    | HowMany
    | HowLong
    | Alternative


list : Parts whole -> List Part
list (Parts parts) =
    parts


madeWith : constructor -> Parts constructor
madeWith =
    always (Parts [])


with : Parts part -> Parts (part -> rest) -> Parts rest
with (Parts added) (Parts parts) =
    Parts (parts ++ added)


record : constructor -> Fields record constructor
record =
    always (Fields [])


field : (record -> part) -> Parts part -> Fields record (part -> rest) -> Fields record rest
field =
    always (\(Parts added) (Fields parts) -> Fields (parts ++ added))


endRecord : Fields record record -> Parts record
endRecord (Fields parts) =
    Parts parts


oneOf : (option -> matcher) -> Parts (option -> matcher)
oneOf =
    always (Parts [])


or : Parts option -> Parts (option -> rest) -> Parts rest
or option =
    with (quantified Alternative option)


endOneOf : Parts (whole -> whole) -> Parts whole
endOneOf (Parts parts) =
    Parts parts


{-| For a type without arguments that has a word for every value. Name the list `all`: `lint:elm-review` then checks that it has them all.
-}
anyOf : (option -> Word option) -> List option -> Parts option
anyOf toWord =
    List.concatMap (toWord >> named Alternative >> list) >> Parts


one : Word part -> Parts part
one word =
    named One word


numberOf : Word counted -> Parts Int
numberOf =
    named HowMany


secondsOf : Word timed -> Parts Int
secondsOf =
    named HowLong


named : Quantity -> Word meaning -> Parts part
named quantity word =
    Parts [ { name = Defined (Word.definition word), quantity = quantity } ]


called : String -> Parts part
called name =
    Parts [ { name = Plain name, quantity = One } ]


{-| For what the code needs and an athlete never sees.
-}
notShown : Parts part
notShown =
    Parts []


inWords : Parts String
inWords =
    Parts []


{-| For a part that has a word of its own where it is used, as a prescription can be a warm-up.
-}
knownAs : Word role -> Parts part -> Parts part
knownAs word (Parts parts) =
    parts |> List.map (\part -> { part | name = Defined (Word.definition word) }) |> Parts


optional : Parts part -> Parts (Maybe part)
optional =
    quantified Optional


oneOrMore : Parts part -> Parts (NonEmpty part)
oneOrMore =
    quantified OneOrMore


anyNumber : Parts part -> Parts (List part)
anyNumber =
    quantified AnyNumber


both : Parts first -> Parts second -> Parts ( first, second )
both (Parts first) (Parts second) =
    Parts (first ++ second)


quantified : Quantity -> Parts part -> Parts whole
quantified quantity (Parts parts) =
    parts |> List.map (\part -> { part | quantity = quantity }) |> Parts
