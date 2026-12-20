module ExplorerTest exposing (suite)

import Bridge exposing (Reply(..))
import Camera exposing (Camera, Draft, Mode(..))
import Expect
import Json.Encode as E
import Route exposing (Location, Place)
import Test exposing (Test, describe, test)


start : Place
start =
    Place "seahorse" "Seahorse Valley" (Camera -0.7435 0.1314 1000 512 Blocks)


suite : Test
suite =
    describe "Explorer"
        [ test "wheel up centers the cell under the pointer at twice the zoom" <|
            \_ ->
                let
                    next : Camera
                    next =
                        Camera.zoomAt 2 0.2 0.25 (Camera -0.5 0 1 256 Density)
                in
                Expect.all
                    [ \c -> Expect.within (Expect.Absolute 1.0e-12) -1.7 c.x
                    , \c -> Expect.within (Expect.Absolute 1.0e-12) (-80 / 150) c.y
                    , \c -> Expect.equal ( 2, Density ) ( c.zoom, c.mode )
                    ]
                    next
        , test "wheel down halves the zoom and keeps the view still at the lower bound" <|
            \_ ->
                let
                    c : Camera
                    c =
                        Camera -1 0 2 256 Blocks
                in
                c |> Camera.zoomAt 0.5 0.5 0.5 |> Camera.zoomAt 0.5 0 0 |> Expect.equal { c | zoom = 1 }
        , test "glyph preference travels with preset links without a custom center" <|
            \_ ->
                let
                    loc : Location
                    loc =
                        Location "mini" "density" "" "lang=en" "#demo"

                    route : Route.Route
                    route =
                        Route.restore start loc
                in
                Expect.equal ( Density, "?lang=en&place=mini&mode=density#demo" )
                    ( route.camera.mode, Route.href loc route )
        , test "links from before custom iteration counts retain their mode" <|
            \_ ->
                (Route.restore start (Location "set" "" "-1,0,4,density" "" "")).camera
                    |> Expect.equal (Camera -1 0 4 256 Density)
        , test "custom inputs use the same bounds as URL coordinates" <|
            \_ ->
                let
                    loc : Location
                    loc =
                        Location "set" "" "-1.12,0.03,50,density,380" "" ""
                in
                Camera.parse Density (Draft "-1.12" "0.03" "50" "380")
                    |> Expect.equal (Ok (Route.restore start loc).camera)
        , test "reject malformed centers and invalid zoom or limits" <|
            \_ ->
                [ Draft "nan" "0" "1" "256", Draft "0" "5" "1" "256", Draft "0" "0" "0" "256", Draft "0" "0" "1" "1025" ]
                    |> List.filterMap (Camera.parse Blocks >> Result.toMaybe)
                    |> Expect.equal []
        , test "reject missing, null and wrong-typed request IDs" <|
            \_ ->
                [ [], [ ( "id", E.null ) ], [ ( "id", E.string "1" ) ] ]
                    |> List.filterMap (\fields -> E.object (( "type", E.string "painted" ) :: fields) |> Bridge.decode |> Result.toMaybe)
                    |> Expect.equal []
        , test "decode a successful worker response" <|
            \_ ->
                Bridge.decode (E.object [ ( "type", E.string "painted" ), ( "id", E.int 7 ) ])
                    |> Expect.equal (Ok (Painted 7))
        ]
