module UI.VideoPlayer exposing (view)

import Html exposing (Html)
import Html.Attributes as Attr


view : { name : String, address : String } -> Html msg
view { name, address } =
    Html.iframe
        [ Attr.src address
        , Attr.title ("Video of " ++ name)
        , Attr.attribute "allow" "encrypted-media; picture-in-picture"
        , Attr.attribute "allowfullscreen" ""
        , Attr.attribute "loading" "lazy"
        , Attr.class "video-player w-full rounded-card"
        ]
        []
