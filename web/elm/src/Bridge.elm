module Bridge exposing (History(..), Reply(..), decode, render)

import Camera exposing (Camera)
import Json.Decode as D exposing (Decoder)
import Json.Encode as E
import Route exposing (Location)


type History
    = Push
    | Replace
    | Keep


type Reply
    = Painted Int
    | Failure Int String
    | Copied Int Bool
    | Navigated Location


replyDecoder : Decoder Reply
replyDecoder =
    D.field "type" D.string
        |> D.andThen
            (\kind ->
                let
                    token : Decoder Int
                    token =
                        D.field "id" D.int
                in
                case kind of
                    "painted" ->
                        D.map Painted token

                    "failed" ->
                        D.map2 Failure token (D.field "reason" D.string)

                    "copied" ->
                        D.map2 Copied token (D.field "ok" D.bool)

                    "navigate" ->
                        D.map Navigated (D.field "location" Route.decoder)

                    _ ->
                        D.fail "Unknown browser response"
            )


decode : D.Value -> Result D.Error Reply
decode =
    D.decodeValue replyDecoder


render : Int -> History -> String -> String -> Camera -> E.Value
render token history url title c =
    let
        operation : String
        operation =
            case history of
                Push ->
                    "push"

                Replace ->
                    "replace"

                Keep ->
                    "keep"
    in
    E.object
        [ ( "type", E.string "render" )
        , ( "id", E.int token )
        , ( "history", E.string operation )
        , ( "href", E.string url )
        , ( "title", E.string title )
        , ( "x", E.float c.x )
        , ( "y", E.float c.y )
        , ( "zoom", E.float c.zoom )
        , ( "limit", E.int c.limit )
        , ( "mode", E.string (Camera.modeName c.mode) )
        ]
