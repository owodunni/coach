module Exercises.VideoView exposing (view)

import Exercises.Video as Video exposing (Video)
import Html exposing (Html)
import Html.Attributes as Attr


view : { shown | name : String, video : Maybe Video } -> Html msg
view { name, video } =
    case video of
        Just found ->
            Html.iframe
                [ Attr.src (Video.playerAddress found)
                , Attr.title ("Video of " ++ name)
                , Attr.attribute "allow" "encrypted-media; picture-in-picture"
                , Attr.attribute "allowfullscreen" ""
                , Attr.attribute "loading" "lazy"
                , Attr.class "video-player w-full rounded-card"
                ]
                []

        Nothing ->
            Html.text ""
