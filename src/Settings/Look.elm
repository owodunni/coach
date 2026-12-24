module Settings.Look exposing (Appearance(..), Look, Theme(..), appearanceId, appearances, fromIds, themeId, themeName, themes)

{-| The colours the app wears: light or dark, and which accent.
-}


type alias Look =
    { appearance : Appearance
    , theme : Theme
    }


type Appearance
    = FollowSystem
    | Light
    | Dark


type Theme
    = Green
    | Blue
    | Violet
    | Orange
    | Teal
    | Gold
    | Mono


appearances : List Appearance
appearances =
    [ FollowSystem, Light, Dark ]


themes : List Theme
themes =
    [ Green, Blue, Violet, Orange, Teal, Gold, Mono ]


{-| Another version of the app may have saved something that this one does not know.
-}
fromIds : { appearance : Maybe String, theme : Maybe String } -> Look
fromIds ids =
    { appearance = appearances |> withId appearanceId ids.appearance |> Maybe.withDefault FollowSystem
    , theme = themes |> withId themeId ids.theme |> Maybe.withDefault Green
    }


withId : (a -> String) -> Maybe String -> List a -> Maybe a
withId toId id =
    List.filter (\candidate -> Just (toId candidate) == id) >> List.head


{-| What the style sheet calls it, and what is saved on the phone.
-}
appearanceId : Appearance -> String
appearanceId appearance =
    case appearance of
        FollowSystem ->
            "system"

        Light ->
            "light"

        Dark ->
            "dark"


{-| What the style sheet calls it, and what is saved on the phone.
-}
themeId : Theme -> String
themeId =
    themeName >> String.toLower


themeName : Theme -> String
themeName theme =
    case theme of
        Green ->
            "Green"

        Blue ->
            "Blue"

        Violet ->
            "Violet"

        Orange ->
            "Orange"

        Teal ->
            "Teal"

        Gold ->
            "Gold"

        Mono ->
            "Mono"
