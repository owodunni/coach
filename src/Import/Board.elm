module Import.Board exposing (Reading, read)

{-| Reads a workout as a box writes it on the board. Whatever it does not
understand it says so, instead of dropping it.
-}

import Exercises.Exercise exposing (Exercise)
import Timer.Format as Format exposing (Format(..))
import Workouts.Workout exposing (Company(..), Movement, Workout)


type alias Reading =
    { workout : Maybe Workout
    , unread : List String
    }


type alias Notes =
    { style : Maybe Style
    , minutes : Maybe Int
    , rounds : Maybe Int
    , scheme : Maybe String
    , company : Company
    , movements : List Movement
    , unread : List String
    }


type Style
    = ForTimeStyle
    | AmrapStyle
    | EmomStyle
    | TabataStyle


read : List Exercise -> String -> Reading
read exercises text =
    let
        notes : Notes
        notes =
            text
                |> String.lines
                |> List.concatMap (String.replace ": " "\n" >> String.replace ", " "\n" >> String.lines)
                |> List.map String.trim
                |> List.filter (not << String.isEmpty)
                |> List.foldl (readLine exercises) blankNotes
    in
    { workout =
        if List.isEmpty notes.movements then
            Nothing

        else
            Maybe.map (toWorkout notes) (toFormat notes)
    , unread = List.reverse notes.unread
    }


blankNotes : Notes
blankNotes =
    { style = Nothing
    , minutes = Nothing
    , rounds = Nothing
    , scheme = Nothing
    , company = Solo
    , movements = []
    , unread = []
    }


toWorkout : Notes -> Format -> Workout
toWorkout notes format =
    { name = "Imported workout"
    , company = notes.company
    , format = format
    , movements = notes.movements |> List.reverse |> List.map (withScheme notes.scheme)
    }


{-| Under "21-15-9" the exercises are listed without a number of their own.
-}
withScheme : Maybe String -> Movement -> Movement
withScheme scheme movement =
    if String.any Char.isDigit movement.dose then
        movement

    else
        { movement | dose = String.trim (Maybe.withDefault "" scheme ++ " " ++ movement.dose) }


toFormat : Notes -> Maybe Format
toFormat notes =
    case notes.style of
        Just AmrapStyle ->
            Maybe.map (\minutes -> Amrap { seconds = minutes * 60 }) notes.minutes

        Just EmomStyle ->
            [ notes.minutes, notes.rounds ]
                |> List.filterMap identity
                |> List.head
                |> Maybe.map (\rounds -> Emom { rounds = rounds })

        Just TabataStyle ->
            Just Format.tabata

        Just ForTimeStyle ->
            Just (forTime notes)

        Nothing ->
            Maybe.map (\_ -> forTime notes) notes.rounds


forTime : Notes -> Format
forTime notes =
    ForTime
        { rounds = Maybe.withDefault 1 notes.rounds
        , capSeconds = Maybe.withDefault 30 notes.minutes * 60
        }


readLine : List Exercise -> String -> Notes -> Notes
readLine exercises line notes =
    case findMovement exercises line of
        Just movement ->
            case readTiming Nothing line notes of
                Just timed ->
                    { timed | unread = line :: timed.unread }

                Nothing ->
                    { notes | movements = movement :: notes.movements }

        Nothing ->
            readTiming (findScheme line) line notes
                |> Maybe.withDefault { notes | unread = line :: notes.unread }


{-| Nothing when the line says nothing about timing, or contradicts an earlier
line, as when the board has two workouts on it.
-}
readTiming : Maybe String -> String -> Notes -> Maybe Notes
readTiming scheme line notes =
    let
        words : List String
        words =
            timingWords line

        style : Maybe Style
        style =
            findStyle words

        rounds : Maybe Int
        rounds =
            case scheme of
                Just reps ->
                    Just (List.length (String.split "-" reps))

                Nothing ->
                    numberBefore [ "round", "rounds", "rft" ] words

        minutes : Maybe Int
        minutes =
            if style == Nothing && not (List.member "cap" words) then
                Nothing

            else
                firstJust
                    [ numberBefore [ "min", "mins", "minute", "minutes", "amrap", "emom", "cap" ] words
                    , numberBefore [ "amrap", "emom", "cap" ] (List.reverse words)
                    ]

        withPartner : Bool
        withPartner =
            List.any (\word -> List.member word words) [ "partner", "partners", "pair", "pairs" ]

        contradicts : (Notes -> Maybe a) -> Maybe a -> Bool
        contradicts earlier found =
            found /= Nothing && earlier notes /= Nothing
    in
    if style == Nothing && rounds == Nothing && minutes == Nothing && not withPartner then
        Nothing

    else if contradicts .style style || contradicts .rounds rounds || contradicts .minutes minutes then
        Nothing

    else
        Just
            { notes
                | style = firstJust [ style, notes.style ]
                , rounds = firstJust [ rounds, notes.rounds ]
                , minutes = firstJust [ minutes, notes.minutes ]
                , scheme = firstJust [ scheme, notes.scheme ]
                , company =
                    if withPartner then
                        WithPartner

                    else
                        notes.company
            }


findStyle : List String -> Maybe Style
findStyle words =
    let
        says : String -> Bool
        says phrase =
            String.contains (" " ++ phrase ++ " ") (" " ++ String.join " " words ++ " ")
    in
    [ ( "amrap", AmrapStyle )
    , ( "as many rounds as possible", AmrapStyle )
    , ( "emom", EmomStyle )
    , ( "every minute on the minute", EmomStyle )
    , ( "tabata", TabataStyle )
    , ( "for time", ForTimeStyle )
    , ( "rft", ForTimeStyle )
    ]
        |> List.filter (Tuple.first >> says)
        |> List.head
        |> Maybe.map Tuple.second


{-| The reps of each round, as in "21-15-9". Only a line that starts with them
counts, since "24-20 kg" further on is a weight.
-}
findScheme : String -> Maybe String
findScheme line =
    line |> String.words |> List.take 1 |> List.filter isScheme |> List.head


isScheme : String -> Bool
isScheme word =
    case String.split "-" word of
        [ _ ] ->
            False

        parts ->
            List.all (\part -> positive part /= Nothing) parts


numberBefore : List String -> List String -> Maybe Int
numberBefore units words =
    List.map2 Tuple.pair words (List.drop 1 words)
        |> List.filter (\( _, unit ) -> List.member unit units)
        |> List.filterMap (Tuple.first >> positive)
        |> List.head


positive : String -> Maybe Int
positive word =
    String.toInt word
        |> Maybe.andThen
            (\number ->
                if number >= 1 then
                    Just number

                else
                    Nothing
            )


{-| Lower case, with numbers and units apart: "12min" and "12-min" are the same.
-}
timingWords : String -> List String
timingWords line =
    line
        |> String.toLower
        |> String.foldl
            (\char ( previousIsDigit, result ) ->
                ( Char.isDigit char
                , if not (Char.isAlphaNum char) then
                    result ++ " "

                  else if Char.isDigit char /= previousIsDigit then
                    result ++ " " ++ String.fromChar char

                  else
                    result ++ String.fromChar char
                )
            )
            ( False, "" )
        |> Tuple.second
        |> String.words


{-| The exercise with the longest name in the line, so that "goblet squats" are
not taken for "squats".
-}
findMovement : List Exercise -> String -> Maybe Movement
findMovement exercises line =
    exercises
        |> List.concatMap (\exercise -> List.map (Tuple.pair exercise) (exercise.name :: exercise.aliases))
        |> List.sortBy (\( _, name ) -> -(List.length (nameWords name)))
        |> List.filterMap
            (\( exercise, name ) ->
                around (nameWords name) (splitHyphens line)
                    |> Maybe.map (\dose -> { dose = dose, exercise = exercise })
            )
        |> List.head


{-| What is left of the line without the name, or Nothing when it is not there.
-}
around : List String -> List String -> Maybe String
around name words =
    let
        length : Int
        length =
            List.length name
    in
    List.range 0 (List.length words - length)
        |> List.filter (\index -> (words |> List.drop index |> List.take length |> List.map singular) == name)
        |> List.head
        |> Maybe.map
            (\index ->
                [ List.take index words, List.drop (index + length) words ]
                    |> List.filter (not << List.isEmpty)
                    |> List.map (String.join " ")
                    |> String.join ", "
            )


nameWords : String -> List String
nameWords name =
    name |> splitHyphens |> List.map singular


{-| "Sit-ups" and "sit ups" are the same, but "20-24 kg" stays a range.
-}
splitHyphens : String -> List String
splitHyphens line =
    line
        |> String.words
        |> List.concatMap
            (\word ->
                if String.any Char.isDigit word then
                    [ word ]

                else
                    String.split "-" word
            )


{-| Good enough to compare names: both sides go through it.
-}
singular : String -> String
singular word =
    let
        letters : String
        letters =
            word |> String.toLower |> String.filter (\char -> Char.isAlphaNum char || char == '&')
    in
    if String.endsWith "es" letters && (String.endsWith "sses" letters || String.endsWith "ches" letters) then
        String.dropRight 2 letters

    else if String.endsWith "s" letters && not (String.endsWith "ss" letters) then
        String.dropRight 1 letters

    else
        letters


firstJust : List (Maybe a) -> Maybe a
firstJust =
    List.filterMap identity >> List.head
