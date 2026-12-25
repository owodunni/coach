module Settings.Look exposing (Appearance(..), Look, Platform(..), Theme(..), appearanceId, appearances, fromIds, platformId, platformName, platforms, themeId, themeName, themes)

{-| What the app wears: light or dark, which accent, and the look of which platform. An id is what the
style sheet calls each, and what is saved on the phone.
-}


type alias Look =
    { appearance : Appearance
    , theme : Theme
    , platform : Platform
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


{-| Only a preview lets you choose. Every device but those of Apple gets the look of Android.
-}
type Platform
    = Android
    | Ios


appearances : List Appearance
appearances =
    [ FollowSystem, Light, Dark ]


themes : List Theme
themes =
    [ Green, Blue, Violet, Orange, Teal, Gold, Mono ]


platforms : List Platform
platforms =
    [ Android, Ios ]


{-| Another version of the app may have saved something that this one does not know.
-}
fromIds : { appearance : Maybe String, theme : Maybe String, platform : Maybe String } -> Look
fromIds ids =
    { appearance = appearances |> withId appearanceId ids.appearance |> Maybe.withDefault FollowSystem
    , theme = themes |> withId themeId ids.theme |> Maybe.withDefault Green
    , platform = platforms |> withId platformId ids.platform |> Maybe.withDefault Android
    }


withId : (a -> String) -> Maybe String -> List a -> Maybe a
withId toId id =
    List.filter (\candidate -> Just (toId candidate) == id) >> List.head


appearanceId : Appearance -> String
appearanceId appearance =
    case appearance of
        FollowSystem ->
            "system"

        Light ->
            "light"

        Dark ->
            "dark"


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


platformId : Platform -> String
platformId =
    platformName >> String.toLower


platformName : Platform -> String
platformName platform =
    case platform of
        Android ->
            "Android"

        Ios ->
            "iOS"
