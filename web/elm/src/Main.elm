port module Main exposing (Model, Msg, main)

import Bridge exposing (History(..), Reply(..))
import Browser
import Camera exposing (Camera, Draft, Mode(..))
import Html exposing (Html, a, aside, button, canvas, code, div, em, form, h1, h2, img, input, label, p, pre, section, small, span, text)
import Html.Attributes as A
import Html.Events as Events
import Json.Decode as D
import Json.Encode as E
import Route exposing (Location, Place, Route)
import Surface exposing (Action(..), Point)


port request : E.Value -> Cmd msg


port response : (D.Value -> msg) -> Sub msg


type Phase
    = Loading
    | Rendering
    | Visible
    | Canceled
    | Unavailable String


type Copy
    = Idle
    | Success
    | Manual


type alias Drag =
    { start : Point, dx : Float, dy : Float }


type alias Session =
    { start : Place
    , program : String
    , picture : String
    , alt : String
    , location : Location
    , route : Route
    , displayed : Maybe Route
    , phase : Phase
    , token : Int
    , drag : Maybe Drag
    , fields : Draft
    , validation : Maybe String
    , copy : Copy
    }


type Model
    = Invalid String
    | Active Session


type Msg
    = Input Action
    | Jump Place
    | Select Mode
    | Edit Draft
    | Submit
    | Cancel
    | CopyCommand
    | Response D.Value


main : Program D.Value Model Msg
main =
    Browser.element
        { init = init
        , update =
            \msg model ->
                case model of
                    Invalid _ ->
                        ( model, Cmd.none )

                    Active s ->
                        update msg s
        , view =
            \model ->
                case model of
                    Invalid reason ->
                        p [ A.attribute "role" "alert" ] [ text reason ]

                    Active s ->
                        view s
        , subscriptions = \_ -> response Response
        }


init : D.Value -> ( Model, Cmd Msg )
init flags =
    let
        decoder : D.Decoder { command : String, picture : String, alt : String, location : Location }
        decoder =
            D.map4 (\command picture alt location -> { command = command, picture = picture, alt = alt, location = location })
                (D.field "command" D.string)
                (D.field "picture" D.string)
                (D.field "alt" D.string)
                (D.field "location" Route.decoder)
    in
    case D.decodeValue decoder flags of
        Err _ ->
            ( Invalid "The initial view could not be read. See the local instructions below.", Cmd.none )

        Ok config ->
            case Route.opening config.command of
                Err reason ->
                    ( Invalid reason, Cmd.none )

                Ok ( program, start ) ->
                    let
                        route : Route
                        route =
                            Route.restore start config.location
                    in
                    draw Keep
                        route
                        { start = start
                        , program = program
                        , picture = config.picture
                        , alt = config.alt
                        , location = config.location
                        , route = route
                        , displayed = Nothing
                        , phase = Loading
                        , token = 0
                        , drag = Nothing
                        , fields = Camera.draft route.camera
                        , validation = Nothing
                        , copy = Idle
                        }


stay : Session -> ( Model, Cmd Msg )
stay s =
    ( Active s, Cmd.none )


pageTitle : Route -> String
pageTitle route =
    if route.place.slug == "seahorse" then
        "Mandelbrot-TUI"

    else
        "Mandelbrot-TUI · " ++ route.place.label


draw : History -> Route -> Session -> ( Model, Cmd Msg )
draw history route s =
    let
        token : Int
        token =
            s.token + 1

        next : Session
        next =
            { s
                | token = token
                , route = route
                , drag = Nothing
                , fields = Camera.draft route.camera
                , phase =
                    if s.displayed == Nothing then
                        Loading

                    else
                        Rendering
                , validation = Nothing
                , copy = Idle
            }
    in
    ( Active next
    , request (Bridge.render token history (Route.href s.location route) (pageTitle route) route.camera)
    )


refine : Session -> Camera -> ( Model, Cmd Msg )
refine s c =
    if c == s.route.camera then
        stay { s | drag = Nothing, validation = Nothing }

    else
        draw Replace (Route s.route.place c) s


unavailable : Session -> String -> ( Model, Cmd Msg )
unavailable s reason =
    ( Active { s | phase = Unavailable reason, token = s.token + 1, displayed = Nothing, drag = Nothing, route = Route.destination Blocks s.start }
    , request (E.object [ ( "type", E.string "stop" ) ])
    )


receive : D.Value -> Session -> ( Model, Cmd Msg )
receive payload s =
    case Bridge.decode payload of
        Err _ ->
            unavailable s "Invalid renderer response."

        Ok (Navigated location) ->
            draw Keep (Route.restore s.start location) { s | location = location }

        Ok (Failure token reason) ->
            if token == s.token then
                unavailable s reason

            else
                stay s

        Ok (Painted token) ->
            if token == s.token then
                stay { s | displayed = Just s.route, phase = Visible }

            else
                stay s

        Ok (Copied token ok) ->
            if token == s.token then
                stay
                    { s
                        | copy =
                            if ok then
                                Success

                            else
                                Manual
                    }

            else
                stay s


update : Msg -> Session -> ( Model, Cmd Msg )
update msg s =
    let
        c : Camera
        c =
            s.route.camera
    in
    case msg of
        Response payload ->
            receive payload s

        Edit fields ->
            stay { s | fields = fields, validation = Nothing }

        Submit ->
            case Camera.parse c.mode s.fields of
                Ok camera ->
                    refine s camera

                Err reason ->
                    stay { s | validation = Just reason }

        Jump place ->
            draw Push (Route.destination c.mode place) s

        Select mode ->
            refine s { c | mode = mode }

        CopyCommand ->
            ( Active s
            , request (E.object [ ( "type", E.string "copy" ), ( "id", E.int s.token ), ( "text", E.string (Camera.command s.program c) ) ])
            )

        Cancel ->
            case s.displayed of
                Nothing ->
                    stay s

                Just previous ->
                    ( Active { s | phase = Canceled, token = s.token + 1, route = previous, fields = Camera.draft previous.camera, drag = Nothing }
                    , request (E.object [ ( "type", E.string "cancel" ), ( "href", E.string (Route.href s.location previous) ), ( "title", E.string (pageTitle previous) ) ])
                    )

        Input action ->
            case action of
                Reset ->
                    draw Push (Route.destination Blocks s.start) s

                Toggle ->
                    refine s
                        { c
                            | mode =
                                if c.mode == Blocks then
                                    Density

                                else
                                    Blocks
                        }

                Zoom factor x y ->
                    refine s (Camera.zoomAt factor x y c)

                Pan x y ->
                    refine s (Camera.move x y c)

                Press point ->
                    stay { s | drag = Just (Drag point 0 0) }

                Motion x y pointer ->
                    case s.drag of
                        Nothing ->
                            stay s

                        Just drag ->
                            if drag.start.id == pointer then
                                stay { s | drag = Just (Drag drag.start (x - drag.start.x) (y - drag.start.y)) }

                            else
                                stay s

                CancelDrag ->
                    stay { s | drag = Nothing }

                Release x y pointer ->
                    case s.drag of
                        Nothing ->
                            stay s

                        Just drag ->
                            if drag.start.id == pointer then
                                release x y drag.start c s

                            else
                                stay s


release : Float -> Float -> Point -> Camera -> Session -> ( Model, Cmd Msg )
release x y point c s =
    let
        dx : Float
        dx =
            point.x - x

        dy : Float
        dy =
            point.y - y
    in
    if dx * dx + dy * dy > 16 then
        refine s (Camera.move (dx / point.width) (dy / point.height) c)

    else
        refine s (Camera.zoomAt 2 point.horizontal point.vertical c)


jumpLink : Session -> Place -> Html Msg
jumpLink s place =
    let
        click : D.Decoder ( Msg, Bool )
        click =
            D.map5 (\ctrl shift alt meta key -> ( Jump place, not (ctrl || shift || alt || meta || key /= 0) ))
                (D.field "ctrlKey" D.bool)
                (D.field "shiftKey" D.bool)
                (D.field "altKey" D.bool)
                (D.field "metaKey" D.bool)
                (D.field "button" D.int)
                |> D.andThen
                    (\pair ->
                        if Tuple.second pair then
                            D.succeed pair

                        else
                            D.fail "Native navigation"
                    )
    in
    a
        ([ A.href (Route.href s.location (Route.destination s.route.camera.mode place))
         , A.attribute "data-place" place.slug
         , Events.preventDefaultOn "click" click
         ]
            ++ (if s.route.place.slug == place.slug then
                    [ A.attribute "aria-current" "location" ]

                else
                    []
               )
        )
        [ span [] [ text place.label ], small [] [ text (Camera.scale place.camera.zoom) ] ]


modeButton : Mode -> Mode -> String -> Html Msg
modeButton active mode name =
    button
        [ A.attribute "data-mode" (Camera.modeName mode)
        , A.attribute "aria-pressed"
            (if active == mode then
                "true"

             else
                "false"
            )
        , Events.onClick (Select mode)
        ]
        [ text name ]


controls : Session -> Html Msg
controls s =
    let
        mode : Mode
        mode =
            s.route.camera.mode
    in
    aside [ A.id "controls", A.attribute "aria-label" "Explorer controls", A.hidden (s.displayed == Nothing) ]
        [ h2 [] [ text "Jump to" ]
        , div [ A.class "places" ] (List.map (jumpLink s) (Route.places s.start))
        , div [ A.class "buttons" ]
            [ button [ A.id "minus", A.attribute "aria-label" "Zoom out", Events.onClick (Input (Zoom 0.5 0.5 0.5)) ] [ text "−" ]
            , button [ A.id "plus", A.attribute "aria-label" "Zoom in", Events.onClick (Input (Zoom 2 0.5 0.5)) ] [ text "+" ]
            , button [ A.id "reset", Events.onClick (Input Reset) ] [ text "↺ Reset" ]
            ]
        , div [ A.class "switch" ] [ modeButton mode Blocks "Blocks", modeButton mode Density "ASCII" ]
        , button [ A.id "cancel", A.hidden (s.phase /= Rendering), Events.onClick Cancel ] [ text "Cancel render" ]
        ]


parameters : Session -> Html Msg
parameters s =
    let
        d : Draft
        d =
            s.fields

        field : String -> String -> String -> (String -> Draft) -> Html Msg
        field name title value change =
            label [] [ text title, input [ A.name name, A.value value, A.maxlength 32, A.spellcheck False, Events.onInput (Edit << change) ] [] ]
    in
    form [ A.id "parameters", Events.onSubmit Submit, A.hidden (s.displayed == Nothing) ]
        [ field "center-re" "Real center" d.x (\v -> { d | x = v })
        , field "center-im" "Imaginary center" d.y (\v -> { d | y = v })
        , field "zoom" "Zoom" d.zoom (\v -> { d | zoom = v })
        , field "max-iter" "Iterations" d.limit (\v -> { d | limit = v })
        , button [ A.type_ "submit" ] [ text "Render" ]
        , p [ A.attribute "role" "alert", A.hidden (s.validation == Nothing) ] [ text (Maybe.withDefault "" s.validation) ]
        ]


status : Phase -> String
status phase =
    case phase of
        Loading ->
            "Loading…"

        Rendering ->
            "Rendering…"

        Visible ->
            "Live · WebAssembly"

        Canceled ->
            "Render canceled"

        Unavailable _ ->
            "Static preview"


instructions : Phase -> String
instructions phase =
    case phase of
        Unavailable reason ->
            reason ++ " Use the command below to explore this spiral locally."

        _ ->
            "Scroll over the fractal to zoom in or out. Tap or click to zoom in. Drag to pan."


terminal : Session -> Html Msg
terminal s =
    let
        c : Camera
        c =
            s.route.camera

        preview : Bool
        preview =
            s.displayed == Nothing

        offset : List (Html.Attribute Msg)
        offset =
            case s.drag of
                Nothing ->
                    []

                Just drag ->
                    [ Surface.dragStyle drag.dx drag.dy ]
    in
    section [ A.class "display", A.attribute "aria-label" "Fractal explorer" ]
        [ div [ A.class "bar" ]
            [ span [ A.id "status", A.class "signal", A.attribute "role" "status" ] [ text (status s.phase) ]
            , span [ A.id "scale" ] [ text (Camera.scale c.zoom) ]
            ]
        , div [ A.class "screen" ]
            [ img [ A.id "preview", A.src s.picture, A.alt s.alt, A.hidden (not preview) ] []
            , canvas
                ([ A.id "view"
                 , A.width 1200
                 , A.height 608
                 , A.hidden preview
                 , A.tabindex 0
                 , A.attribute "role" "application"
                 , A.attribute "aria-label" "Mandelbrot terminal"
                 , A.attribute "aria-describedby" "hint keys"
                 ]
                    ++ offset
                    ++ Surface.attributes Input
                )
                []
            ]
        , div [ A.class "bar bottom" ]
            [ Html.node "output"
                [ A.id "position" ]
                [ text
                    (String.fromFloat c.x
                        ++ (if c.y < 0 then
                                " − "

                            else
                                " + "
                           )
                        ++ String.fromFloat (abs c.y)
                        ++ "i"
                    )
                ]
            , span [ A.id "grid" ] [ text ("150 × 38 / " ++ String.fromInt c.limit ++ " iterations") ]
            ]
        ]


view : Session -> Html Msg
view s =
    let
        copyLabel : String
        copyLabel =
            case s.copy of
                Idle ->
                    "Copy command"

                Success ->
                    "Copied"

                Manual ->
                    "Select and copy"
    in
    div [ A.id "explorer" ]
        [ div [ A.class "heading" ] [ h1 [] [ text "Explore the ", em [] [ text "edge." ] ], p [ A.id "hint" ] [ text (instructions s.phase) ] ]
        , div [ A.id "demo" ] [ terminal s, controls s ]
        , p [ A.id "keys", A.hidden (s.displayed == Nothing) ] [ text "Focus the view and use the arrow keys to pan, + / − to zoom, G to switch glyphs or R to reset." ]
        , parameters s
        , div [ A.class "command" ]
            [ div [ A.class "row" ] [ h2 [] [ text "Open this view locally" ], button [ A.id "copy", A.hidden (s.displayed == Nothing), Events.onClick CopyCommand ] [ text copyLabel ] ]
            , pre [] [ code [ A.id "command" ] [ text (Camera.command s.program s.route.camera) ] ]
            ]
        ]
