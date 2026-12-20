module Camera exposing (Camera, Draft, Mode(..), command, draft, modeName, move, parse, scale, zoomAt)


type Mode
    = Blocks
    | Density


type alias Camera =
    { x : Float, y : Float, zoom : Float, limit : Int, mode : Mode }


type alias Draft =
    { x : String, y : String, zoom : String, limit : String }


draft : Camera -> Draft
draft c =
    Draft (String.fromFloat c.x) (String.fromFloat c.y) (String.fromFloat c.zoom) (String.fromInt c.limit)


parse : Mode -> Draft -> Result String Camera
parse mode d =
    let
        decimal : String -> Maybe Float
        decimal raw =
            let
                s : String
                s =
                    String.trim raw
            in
            if String.any (\ch -> not (Char.isDigit ch || String.contains (String.fromChar ch) ".+-eE")) s then
                Nothing

            else
                String.toFloat s
    in
    case
        Maybe.map4 (\x y z n -> Camera x y z n mode)
            (decimal d.x)
            (decimal d.y)
            (decimal d.zoom)
            (String.toInt (String.trim d.limit))
    of
        Nothing ->
            Err "Enter numeric coordinates, a zoom and a whole iteration count."

        Just c ->
            if abs c.x > 4 || abs c.y > 4 then
                Err "Both coordinates must be between −4 and 4."

            else if c.zoom < 1 || c.zoom > 1.0e9 then
                Err "Zoom must be between 1 and 1,000,000,000."

            else if c.limit < 32 || c.limit > 1024 then
                Err "Choose between 32 and 1,024 iterations."

            else
                Ok c


modeName : Mode -> String
modeName mode =
    case mode of
        Blocks ->
            "blocks"

        Density ->
            "density"


command : String -> Camera -> String
command program c =
    let
        d : Draft
        d =
            draft c

        glyph : String
        glyph =
            case c.mode of
                Blocks ->
                    "--blocks"

                Density ->
                    "--glyph=density"
    in
    String.join " " [ program, glyph, "--center-re", d.x, "--center-im", d.y, "--zoom", d.zoom, "--max-iter", d.limit ]


scale : Float -> String
scale z =
    let
        group : String -> String
        group s =
            if String.length s <= 3 then
                s

            else
                group (String.dropRight 3 s) ++ "," ++ String.right 3 s
    in
    case String.split "." (String.fromFloat z) of
        whole :: rest ->
            String.join "." (group whole :: rest) ++ "×"

        [] ->
            "1×"



-- Match screenToComplex in the native viewport. Each row is two cells tall
-- in units of a column. Rendering has 38 rows below the separate status bar.


move : Float -> Float -> Camera -> Camera
move dx dy c =
    { c
        | x = clamp -4 4 (c.x + 4 * dx / c.zoom)
        , y = clamp -4 4 (c.y + 8 * 38 * dy / (150 * c.zoom))
    }


zoomAt : Float -> Float -> Float -> Camera -> Camera
zoomAt factor horizontal vertical c =
    let
        z : Float
        z =
            clamp 1 1.0e9 (c.zoom * factor)
    in
    if z == c.zoom then
        c

    else
        let
            -- Quantize to the terminal cell under the pointer before centering.
            offset : Int -> Float -> Float
            offset size fraction =
                toFloat (clamp 0 (size - 1) (floor (fraction * toFloat size))) / toFloat size - 0.5

            shifted : Camera
            shifted =
                move (offset 150 horizontal) (offset 38 vertical) c
        in
        { shifted | zoom = z }
