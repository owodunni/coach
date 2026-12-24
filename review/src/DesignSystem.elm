module DesignSystem exposing (DesignSystem, Problem(..), check, fromStyleSheet, none, rolesFor)

{-| The classes a view may use: those the style sheet defines, and those of Tailwind that only
place things.
-}

import Set exposing (Set)


type DesignSystem
    = DesignSystem (Set String)


type alias Role =
    { namespace : String, name : String }


type Problem
    = DarkInView
    | MadeUpValue
    | NotInDesignSystem


none : DesignSystem
none =
    DesignSystem Set.empty


fromStyleSheet : String -> DesignSystem
fromStyleSheet css =
    let
        lines : List String
        lines =
            css |> String.lines |> List.map String.trim
    in
    List.concatMap classesOf (List.filterMap role lines)
        ++ List.filterMap utility lines
        |> Set.fromList
        |> DesignSystem


utility : String -> Maybe String
utility line =
    case String.words line of
        [ "@utility", name, "{" ] ->
            Just name

        _ ->
            Nothing


role : String -> Maybe Role
role line =
    case String.split ":" line of
        declaration :: _ :: _ ->
            namespaces
                |> List.filter (\{ prefix } -> String.startsWith ("--" ++ prefix ++ "-") declaration)
                |> List.head
                |> Maybe.map (\{ prefix } -> { namespace = prefix, name = String.dropLeft (String.length prefix + 3) declaration })
                |> Maybe.andThen
                    (\found ->
                        if found.name == "*" || String.contains "--" found.name then
                            Nothing

                        else
                            Just found
                    )

        _ ->
            Nothing


{-| How Tailwind makes classes from the names in the theme.
-}
namespaces : List { prefix : String, classes : List String }
namespaces =
    [ { prefix = "color", classes = [ "bg", "text" ] }
    , { prefix = "radius", classes = "rounded" :: List.map ((++) "rounded-") [ "t", "r", "b", "l", "tl", "tr", "bl", "br" ] }
    , { prefix = "text", classes = [ "text" ] }
    , { prefix = "font-weight", classes = [ "font" ] }
    , { prefix = "opacity", classes = [ "opacity" ] }
    , { prefix = "icon", classes = [ "icon" ] }
    , { prefix = "container", classes = [ "max-w" ] }
    , { prefix = "spacing", classes = measured }
    ]


classesOf : Role -> List String
classesOf { namespace, name } =
    namespaces
        |> List.filter (\{ prefix } -> prefix == namespace)
        |> List.concatMap .classes
        |> List.map (\class -> class ++ "-" ++ name)


{-| What to use instead of a class that is not allowed.
-}
rolesFor : DesignSystem -> String -> List String
rolesFor (DesignSystem classes) class =
    let
        family : String
        family =
            withoutVariants class |> String.split "-" |> List.head |> Maybe.withDefault ""
    in
    classes
        |> Set.toList
        |> List.filter (\candidate -> String.startsWith (family ++ "-") candidate)


check : DesignSystem -> String -> Maybe Problem
check (DesignSystem classes) class =
    let
        plain : String
        plain =
            withoutVariants class
    in
    if List.member "dark" (String.split ":" class) then
        Just DarkInView

    else if String.any (\char -> String.contains (String.fromChar char) "[]()!") class then
        Just MadeUpValue

    else if Set.member plain classes || onlyPlaces plain then
        Nothing

    else
        Just NotInDesignSystem


withoutVariants : String -> String
withoutVariants class =
    class |> String.split ":" |> List.reverse |> List.head |> Maybe.withDefault class


onlyPlaces : String -> Bool
onlyPlaces class =
    Set.member class placing
        || List.any (\family -> hasValue isMeasure family (withoutMinus class)) measured
        || List.any (\family -> hasValue (String.all Char.isAlpha) family class) named


withoutMinus : String -> String
withoutMinus class =
    if String.startsWith "-" class then
        String.dropLeft 1 class

    else
        class


hasValue : (String -> Bool) -> String -> String -> Bool
hasValue isValue family class =
    String.startsWith (family ++ "-") class && isValue (String.dropLeft (String.length family + 1) class)


isMeasure : String -> Bool
isMeasure value =
    List.member value [ "auto", "full", "min", "max", "fit", "none", "px", "screen", "dvh", "dvw" ]
        || (String.split "/" value |> List.all (String.toFloat >> (/=) Nothing))


{-| Tailwind's classes that take a measure.
-}
measured : List String
measured =
    List.concatMap (\side -> [ "p" ++ side, "m" ++ side, "scroll-p" ++ side, "scroll-m" ++ side ]) [ "", "x", "y", "t", "r", "b", "l" ]
        ++ [ "w", "h", "size", "min-w", "min-h", "max-w", "max-h" ]
        ++ [ "gap", "gap-x", "gap-y", "flex", "basis", "grow", "shrink", "order" ]
        ++ [ "grid-cols", "grid-rows", "col-span", "row-span" ]
        ++ [ "inset", "inset-x", "inset-y", "top", "right", "bottom", "left", "z" ]


{-| Tailwind's classes that end in a word, and place things whatever that word is.
-}
named : List String
named =
    [ "items", "justify", "self", "content", "overflow", "overflow-x", "overflow-y", "cursor", "whitespace", "break", "list" ]


placing : Set String
placing =
    Set.fromList
        [ "flex"
        , "inline-flex"
        , "grid"
        , "block"
        , "inline"
        , "inline-block"
        , "hidden"
        , "relative"
        , "absolute"
        , "fixed"
        , "sticky"
        , "snap-y"
        , "snap-mandatory"
        , "snap-start"
        , "snap-end"
        , "overscroll-contain"
        , "flex-row"
        , "flex-col"
        , "flex-col-reverse"
        , "flex-wrap"
        , "grow"
        , "shrink"
        , "truncate"
        , "sr-only"
        , "tabular-nums"
        , "text-left"
        , "text-center"
        , "text-right"
        , "text-balance"
        ]
