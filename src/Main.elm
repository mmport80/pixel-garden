module Main exposing (main)

import Browser
import Browser.Events as Events
import Canvas
import Color
import Content exposing (Content)
import Html exposing (Html, div, text)
import Html.Attributes exposing (style)
import Html.Events
import Json.Decode as D exposing (Decoder)
import Ports
import Render.Scene as Scene
import Sim.Garden as Garden
import Sim.Save as Save
import Sim.State as State exposing (Action(..), GameEvent(..), GameState, Slot(..))
import Sim.Step as Step
import Sim.Weather as Weather
import Ui.Layout as Layout


main : Program D.Value Model Msg
main =
    Browser.element
        { init = init
        , update = update
        , view = view
        , subscriptions = subscriptions
        }



-- MODEL


type Model
    = Failed String
    | Running Game


type alias Game =
    { state : GameState
    , accumulator : Float
    , width : Int
    , height : Int
    , dpr : Float
    , hidden : Bool
    , paused : Bool
    , speed : Int
    , dev : Bool
    , toast : Maybe Toast

    -- the slot the seed picker is sowing into, when it is open
    , picker : Maybe Int
    }


type alias Toast =
    { text : String
    , msLeft : Float
    }


type alias Flags =
    { content : Content
    , saves : List String
    , seed : Int
    , startWeek : Int
    , width : Int
    , height : Int
    , dpr : Float
    , dev : Bool
    }


flagsDecoder : Decoder Flags
flagsDecoder =
    D.map8 Flags
        Content.decoder
        (D.field "saves" (D.list D.string))
        (D.field "seed" D.int)
        (D.field "startWeek" D.int)
        (D.field "width" D.int)
        (D.field "height" D.int)
        (D.field "dpr" D.float)
        (D.field "dev" D.bool)


{-| The newest save that decodes wins; a corrupt one falls back to the
previous copy, then to a new garden.
-}
firstGoodSave : Content -> List String -> Maybe GameState
firstGoodSave content saves =
    case saves of
        [] ->
            Nothing

        raw :: rest ->
            case Save.decode content raw of
                Ok state ->
                    Just state

                Err _ ->
                    firstGoodSave content rest


init : D.Value -> ( Model, Cmd Msg )
init value =
    case D.decodeValue flagsDecoder value of
        Err err ->
            ( Failed (D.errorToString err), Cmd.none )

        Ok f ->
            ( Running
                { state =
                    firstGoodSave f.content f.saves
                        |> Maybe.withDefault (State.new f.content f.seed f.startWeek)
                , accumulator = 0
                , width = f.width
                , height = f.height
                , dpr = f.dpr
                , hidden = False
                , paused = False
                , speed = 1
                , dev = f.dev
                , toast = Nothing
                , picker = Nothing
                }
            , Cmd.none
            )



-- UPDATE


type Msg
    = Frame Float
    | Resized Int Int
    | PointerDown Float Float
    | VisibilityChanged Events.Visibility
    | KeyDown String


msPerTick : Float
msPerTick =
    100


maxTicksPerFrame : Int
maxTicksPerFrame =
    200


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case model of
        Failed _ ->
            ( model, Cmd.none )

        Running game ->
            updateGame msg game |> Tuple.mapFirst Running


updateGame : Msg -> Game -> ( Game, Cmd Msg )
updateGame msg game =
    case msg of
        Frame dt ->
            frame dt game

        Resized w h ->
            ( { game | width = w, height = h }, Cmd.none )

        PointerDown px py ->
            let
                scale =
                    Layout.scaleFor game.dpr game.width game.height

                p =
                    ( px / scale, py / scale )
            in
            pointer p game

        VisibilityChanged Events.Hidden ->
            ( { game | hidden = True, accumulator = 0 }
            , Ports.saveGame (Save.encode game.state)
            )

        VisibilityChanged Events.Visible ->
            ( { game | hidden = False }, Cmd.none )

        KeyDown key ->
            case key of
                "1" ->
                    runActions [ SelectTool State.Seeds ] game

                "2" ->
                    runActions [ SelectTool State.Can ] game

                "3" ->
                    runActions [ SelectTool State.Hands ] game

                "4" ->
                    runActions [ SelectTool State.Fleece ] game

                "p" ->
                    ( { game | paused = not game.paused }, Cmd.none )

                "+" ->
                    if game.dev then
                        ( { game | speed = nextSpeed game.speed }, Cmd.none )

                    else
                        ( game, Cmd.none )

                "Escape" ->
                    ( { game | picker = Nothing }, Cmd.none )

                _ ->
                    ( game, Cmd.none )


nextSpeed : Int -> Int
nextSpeed speed =
    case speed of
        1 ->
            10

        10 ->
            50

        _ ->
            1


{-| A tap while the seed picker is open picks a crop or closes the picker.
Otherwise it is a tool button, a garden slot, or nothing.
-}
pointer : ( Float, Float ) -> Game -> ( Game, Cmd Msg )
pointer p game =
    case game.picker of
        Just slot ->
            case pickedCrop p game.state of
                Just plantId ->
                    runActions [ Sow slot plantId ] { game | picker = Nothing }

                Nothing ->
                    ( { game | picker = Nothing }, Cmd.none )

        Nothing ->
            case List.filter (\( _, r ) -> Layout.hit r p) Layout.toolButtons of
                ( tool, _ ) :: _ ->
                    runActions [ SelectTool tool ] game

                [] ->
                    case slotAt p of
                        Nothing ->
                            ( game, Cmd.none )

                        Just i ->
                            if game.state.tool == State.Seeds then
                                -- the Seeds tool opens the picker on an empty slot, and does nothing otherwise
                                if List.drop i game.state.slots |> List.head |> (==) (Just Empty) then
                                    ( { game | picker = Just i }, Cmd.none )

                                else
                                    ( game, Cmd.none )

                            else
                                runActions [ TapSlot i ] game


slotAt : ( Float, Float ) -> Maybe Int
slotAt p =
    List.range 0 (Garden.slotCount - 1)
        |> List.filter (\i -> Layout.hit (Layout.slotRect i) p)
        |> List.head


pickedCrop : ( Float, Float ) -> GameState -> Maybe String
pickedCrop p s =
    List.range 0 (List.length s.content.plants - 1)
        |> List.filter (\k -> Layout.hit (Layout.pickerRow k) p)
        |> List.head
        |> Maybe.andThen (\k -> List.drop k s.content.plants |> List.head)
        |> Maybe.map .id


frame : Float -> Game -> ( Game, Cmd Msg )
frame dt game =
    let
        toast =
            game.toast
                |> Maybe.map (\t -> { t | msLeft = t.msLeft - dt })
                |> Maybe.andThen
                    (\t ->
                        if t.msLeft <= 0 then
                            Nothing

                        else
                            Just t
                    )

        base =
            { game | toast = toast }
    in
    if game.paused || game.hidden then
        ( base, Cmd.none )

    else
        let
            acc =
                game.accumulator + min dt 250 * toFloat game.speed

            ticks =
                min maxTicksPerFrame (floor (acc / msPerTick))

            ( state, events ) =
                runTicks ticks ( game.state, [] )
        in
        afterEvents events
            { base
                | state = state
                , accumulator = acc - toFloat ticks * msPerTick
            }


runTicks : Int -> ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
runTicks n ( s, evs ) =
    if n <= 0 then
        ( s, evs )

    else
        let
            ( s2, more ) =
                Step.step s
        in
        runTicks (n - 1) ( s2, evs ++ more )


runActions : List Action -> Game -> ( Game, Cmd Msg )
runActions actions game =
    let
        ( state, events ) =
            List.foldl
                (\a ( s, evs ) ->
                    let
                        ( s2, more ) =
                            Step.apply a s
                    in
                    ( s2, evs ++ more )
                )
                ( game.state, [] )
                actions
    in
    afterEvents events { game | state = state }


{-| Events out: toasts, saves and haptics read the list; they never change the sim.
-}
afterEvents : List GameEvent -> Game -> ( Game, Cmd Msg )
afterEvents events game =
    let
        cmds =
            List.filterMap (eventCmd game) events

        net =
            List.foldl
                (\e n ->
                    case e of
                        MeterChanged d ->
                            n + d

                        _ ->
                            n
                )
                0
                events

        reasons =
            List.filterMap (eventText game.state) events |> List.take 3

        toast =
            if List.isEmpty reasons then
                game.toast

            else
                Just
                    { text =
                        String.join ". " reasons
                            ++ (if net == 0 then
                                    ""

                                else
                                    " (" ++ signed net ++ ")"
                               )
                    , msLeft = 3000
                    }

        save =
            if List.any shouldSave events then
                [ Ports.saveGame (Save.encode game.state) ]

            else
                []
    in
    ( { game | toast = toast }, Cmd.batch (save ++ cmds) )


shouldSave : GameEvent -> Bool
shouldSave e =
    case e of
        WeekStarted _ ->
            True

        PlantSown _ _ ->
            True

        CropHarvested _ _ _ ->
            True

        SlotCleared _ ->
            True

        BedCovered _ _ ->
            True

        YearEnded ->
            True

        _ ->
            False


eventCmd : Game -> GameEvent -> Maybe (Cmd Msg)
eventCmd _ e =
    case e of
        CropHarvested _ _ _ ->
            Just (Ports.vibrate 10)

        _ ->
            Nothing


signed : Int -> String
signed n =
    if n > 0 then
        "+" ++ String.fromInt n

    else
        String.fromInt n


plantName : GameState -> String -> String
plantName s id =
    Content.plantById id s.content |> Maybe.map .name |> Maybe.withDefault id


eventText : GameState -> GameEvent -> Maybe String
eventText s e =
    case e of
        PlantSprouted _ id ->
            Just ("The " ++ String.toLower (plantName s id) ++ " are up!")

        PlantDrooped _ id ->
            Just ("The " ++ String.toLower (plantName s id) ++ " are wilting")

        PlantDied _ id State.Thirst ->
            Just ("The " ++ String.toLower (plantName s id) ++ " dried out")

        PlantDied _ id State.GoneOver ->
            Just ("The " ++ String.toLower (plantName s id) ++ " went over")

        PlantDied _ id State.Frosted ->
            Just ("Frost got the " ++ String.toLower (plantName s id))

        PlantDied _ id State.Blighted ->
            Just ("Blight got the " ++ String.toLower (plantName s id))

        PlantDied _ id State.Rotted ->
            Just ("The " ++ String.toLower (plantName s id) ++ " rotted in the wet")

        PlantFlattened _ id ->
            Just ("The wind knocked the " ++ String.toLower (plantName s id))

        PlantBlighted _ id ->
            Just ("Blight on the " ++ String.toLower (plantName s id))

        MistRose ->
            Just "Blight weather coming"

        CropHarvested _ id _ ->
            Just (plantName s id ++ "!")

        YearEnded ->
            Just "Happy birthday!"

        _ ->
            Nothing



-- SUBSCRIPTIONS


subscriptions : Model -> Sub Msg
subscriptions model =
    case model of
        Failed _ ->
            Sub.none

        Running _ ->
            Sub.batch
                [ Events.onAnimationFrameDelta Frame
                , Events.onResize Resized
                , Events.onVisibilityChange VisibilityChanged
                , Events.onKeyDown (D.map KeyDown (D.field "key" D.string))
                ]



-- VIEW


view : Model -> Html Msg
view model =
    case model of
        Failed err ->
            Html.pre [ style "color" "white", style "padding" "16px", style "white-space" "pre-wrap" ]
                [ text ("Could not start the garden:\n\n" ++ err) ]

        Running game ->
            viewGame game


viewGame : Game -> Html Msg
viewGame game =
    let
        scale =
            Layout.scaleFor game.dpr game.width game.height

        px n =
            String.fromFloat (toFloat n * scale) ++ "px"

        sky =
            Scene.skyColour game.state

        toast =
            case game.toast of
                Just t ->
                    [ div
                        [ style "position" "absolute"
                        , style "left" "0"
                        , style "right" "0"
                        , style "top" (px 34)
                        , style "text-align" "center"
                        , style "font" ("bold " ++ String.fromFloat (8 * scale) ++ "px monospace")
                        , style "color" "white"
                        , style "text-shadow" "1px 1px 0 black"
                        , style "pointer-events" "none"
                        ]
                        [ text t.text ]
                    ]

                Nothing ->
                    []

        devInfo =
            if game.dev then
                [ div
                    [ style "position" "fixed"
                    , style "left" "4px"
                    , style "bottom" "4px"
                    , style "font" "10px monospace"
                    , style "color" "white"
                    ]
                    [ text ("dev x" ++ String.fromInt game.speed ++ "  week " ++ String.fromInt game.state.week ++ "  moisture " ++ String.join "/" (List.map (.moisture >> String.fromInt) game.state.places) ++ "  " ++ Weather.label game.state.weather) ]
                ]

            else
                []
    in
    div
        [ style "position" "fixed"
        , style "inset" "0"
        , style "display" "flex"
        , style "align-items" "center"
        , style "justify-content" "center"
        , style "background" (colourCss sky)
        , style "touch-action" "none"
        ]
        (div
            [ style "position" "relative"
            , style "width" (px Layout.canvasW)
            , style "height" (px Layout.canvasH)
            ]
            (Canvas.toHtml ( Layout.canvasW, Layout.canvasH )
                [ style "display" "block"
                , style "width" (px Layout.canvasW)
                , style "height" (px Layout.canvasH)
                , style "image-rendering" "pixelated"
                , Html.Events.on "pointerdown"
                    (D.map2 PointerDown (D.field "offsetX" D.float) (D.field "offsetY" D.float))
                ]
                (Scene.view game.picker game.state)
                :: toast
            )
            :: devInfo
        )


colourCss : Color.Color -> String
colourCss c =
    let
        { red, green, blue } =
            Color.toRgba c

        ch v =
            String.fromInt (round (v * 255))
    in
    "rgb(" ++ ch red ++ "," ++ ch green ++ "," ++ ch blue ++ ")"
