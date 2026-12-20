module Route exposing (Location, Place, Route, decoder, destination, href, opening, places, restore)

import Camera exposing (Camera, Draft, Mode(..))
import Json.Decode as D exposing (Decoder)


type alias Place =
    { slug : String, label : String, camera : Camera }


type alias Route =
    { place : Place, camera : Camera }


type alias Location =
    { place : String, mode : String, view : String, extra : String, hash : String }


decoder : Decoder Location
decoder =
    D.map5 Location
        (D.field "place" D.string)
        (D.field "mode" D.string)
        (D.field "view" D.string)
        (D.field "extra" D.string)
        (D.field "hash" D.string)



-- The initial view and local invocation come from the README example.


opening : String -> Result String ( String, Place )
opening cmd =
    case String.words cmd of
        [ program, "--blocks", "--center-re", x, "--center-im", y, "--zoom", z, "--max-iter", n ] ->
            Camera.parse Blocks (Draft x y z n)
                |> Result.map (\c -> ( program, Place "seahorse" "Seahorse Valley" c ))

        _ ->
            Err "Invalid opening command."


places : Place -> List Place
places start =
    [ start
    , Place "set" "Full set" (Camera -0.5 0 1 256 Blocks)
    , Place "mini" "Little copy" (Camera -1.769383179195515 0.0042368479187367 1000000 512 Blocks)
    , Place "elephant" "Elephant Valley" (Camera 0.275 0.006 10000 512 Blocks)
    ]


destination : Mode -> Place -> Route
destination mode place =
    let
        camera : Camera
        camera =
            place.camera
    in
    Route place { camera | mode = mode }


restore : Place -> Location -> Route
restore start loc =
    let
        place : Place
        place =
            places start |> List.filter (\p -> p.slug == loc.place) |> List.head |> Maybe.withDefault start

        preset : Route
        preset =
            destination
                (if loc.mode == "density" then
                    Density

                 else
                    Blocks
                )
                place

        custom : String -> Draft -> Route
        custom mode d =
            if mode == "density" || mode == "blocks" then
                Camera.parse
                    (if mode == "density" then
                        Density

                     else
                        Blocks
                    )
                    d
                    |> Result.map (Route place)
                    |> Result.withDefault preset

            else
                preset
    in
    if String.length loc.view > 112 then
        preset

    else
        case String.split "," loc.view of
            [ x, y, z, mode ] ->
                custom mode (Draft x y z (String.fromInt place.camera.limit))

            [ x, y, z, mode, n ] ->
                custom mode (Draft x y z n)

            _ ->
                preset


href : Location -> Route -> String
href loc route =
    let
        c : Camera
        c =
            route.camera

        suffix : String
        suffix =
            if c == (destination c.mode route.place).camera then
                case c.mode of
                    Blocks ->
                        ""

                    Density ->
                        "&mode=density"

            else
                let
                    d : Draft
                    d =
                        Camera.draft c
                in
                "&view=" ++ (String.join "," [ d.x, d.y, d.zoom, Camera.modeName c.mode, d.limit ] |> String.replace "+" "%2B")

        query : String
        query =
            if route.place.slug == "seahorse" && String.isEmpty suffix then
                loc.extra

            else
                String.join "&" (List.filter (not << String.isEmpty) [ loc.extra, "place=" ++ route.place.slug ++ suffix ])
    in
    "?" ++ query ++ loc.hash
