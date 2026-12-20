module Surface exposing (Action(..), Point, attributes, dragStyle)

import Html exposing (Attribute)
import Html.Attributes as A
import Html.Events as Events
import Json.Decode as D exposing (Decoder)


type alias Point =
    { id : Int, x : Float, y : Float, horizontal : Float, vertical : Float, width : Float, height : Float }


type Action
    = Zoom Float Float Float
    | Pan Float Float
    | Reset
    | Toggle
    | Press Point
    | Motion Float Float Int
    | Release Float Float Int
    | CancelDrag


field : String -> Decoder Float
field name =
    D.field name D.float


dimension : String -> Decoder Float
dimension name =
    D.at [ "target", name ] D.float


position : (Float -> Float -> a) -> Decoder a
position build =
    D.map4 (\x y w h -> build (x / w) (y / h))
        (field "offsetX")
        (field "offsetY")
        (dimension "clientWidth")
        (dimension "clientHeight")


pointerId : Decoder Int
pointerId =
    D.field "pointerId" D.int


press : Decoder Action
press =
    D.map2 (\primary button -> primary && button == 0) (D.field "isPrimary" D.bool) (D.field "button" D.int)
        |> D.andThen
            (\valid ->
                if valid then
                    D.map7 Point
                        pointerId
                        (field "clientX")
                        (field "clientY")
                        (D.map2 (\x width -> x / width) (field "offsetX") (dimension "clientWidth"))
                        (D.map2 (\y height -> y / height) (field "offsetY") (dimension "clientHeight"))
                        (dimension "clientWidth")
                        (dimension "clientHeight")
                        |> D.map Press

                else
                    D.fail "Secondary pointer"
            )



-- Keep browser shortcuts and pinch-to-zoom available.


unmodified : Decoder a -> Decoder a
unmodified event =
    D.map3 (\ctrl meta alt -> ctrl || meta || alt)
        (D.field "ctrlKey" D.bool)
        (D.field "metaKey" D.bool)
        (D.field "altKey" D.bool)
        |> D.andThen
            (\modified ->
                if modified then
                    D.fail "Browser shortcut"

                else
                    event
            )


wheel : Decoder Action
wheel =
    field "deltaY"
        |> D.andThen
            (\dy ->
                if dy == 0 then
                    D.fail "Horizontal wheel"

                else
                    position
                        (Zoom
                            (if dy < 0 then
                                2

                             else
                                0.5
                            )
                        )
            )


keys : Decoder Action
keys =
    D.field "key" D.string
        |> D.andThen
            (\key ->
                case String.toLower key of
                    "+" ->
                        D.succeed (Zoom 2 0.5 0.5)

                    "=" ->
                        D.succeed (Zoom 2 0.5 0.5)

                    "-" ->
                        D.succeed (Zoom 0.5 0.5 0.5)

                    "arrowup" ->
                        D.succeed (Pan 0 -0.1)

                    "arrowdown" ->
                        D.succeed (Pan 0 0.1)

                    "arrowleft" ->
                        D.succeed (Pan -0.1 0)

                    "arrowright" ->
                        D.succeed (Pan 0.1 0)

                    "g" ->
                        D.succeed Toggle

                    "r" ->
                        D.succeed Reset

                    _ ->
                        D.fail "Unhandled key"
            )


attributes : (Action -> msg) -> List (Attribute msg)
attributes send =
    let
        handled : String -> Decoder Action -> Attribute msg
        handled name decoder =
            Events.preventDefaultOn name (D.map (\action -> ( send action, True )) (unmodified decoder))

        pointer : String -> (Float -> Float -> Int -> Action) -> Attribute msg
        pointer name build =
            Events.on name (D.map3 build (field "clientX") (field "clientY") pointerId |> D.map send)
    in
    [ handled "wheel" wheel
    , handled "keydown" keys
    , Events.on "pointerdown" (D.map send press)
    , pointer "pointermove" Motion
    , pointer "pointerup" Release
    , Events.on "pointercancel" (D.succeed (send CancelDrag))
    ]


dragStyle : Float -> Float -> Attribute msg
dragStyle dx dy =
    A.style "transform" ("translate(" ++ String.fromFloat dx ++ "px," ++ String.fromFloat dy ++ "px)")
