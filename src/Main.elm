module Main exposing (main)

import Browser
import Browser.Events as Events
import Canvas
import Color
import Content exposing (Content)
import Dict
import Html exposing (Html, div, text)
import Html.Attributes exposing (style)
import Html.Events
import Json.Decode as D exposing (Decoder)
import Ports
import Canvas.Texture exposing (Texture)
import Render.Scene as Scene
import Render.Sprites as Sprites exposing (Sprites)
import Sim.Garden as Garden
import Sim.Life as Life
import Sim.Save as Save
import Sim.State as State exposing (Action(..), GameEvent(..), GameState, Slot(..))
import Sim.Step as Step
import Sim.Weather as Weather
import Ui.Actors as Actors exposing (Actors)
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

    -- lines waiting to be read, (speaker, line); the garden waits while any are left
    , dialogue : List ( String, String )

    -- the title screen, which is also the pause menu; the garden waits while it is open
    , menu : Maybe Menu

    -- the sprite sheets, as they finish loading
    , sprites : Sprites

    -- the last change to the meter, shown as "+2" by the bar while it fades
    , meterPop : Maybe { delta : Int, msLeft : Float }

    -- small words that float up from a slot after a tap: "+5", "done", "cleared"
    , slotPops : List SlotPop

    -- the family moving about (presentation only), and what they are saying
    , actors : Actors
    , bubbles : List Bubble

    -- counts down to T's next run round the grass while he is visiting
    , tRunMs : Float
    }


type alias Bubble =
    { who : String, text : String, msLeft : Float }


type alias SlotPop =
    { slot : Int, text : String, good : Bool, msLeft : Float }


type Panel
    = Home
    | Export
    | Import


type alias Menu =
    { panel : Panel
    , importText : String
    , note : String
    }


homeMenu : Menu
homeMenu =
    { panel = Home, importText = "", note = "" }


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
                (begin
                    (firstGoodSave f.content f.saves
                        |> Maybe.withDefault (State.new f.content f.seed f.startWeek)
                    )
                    { state = State.new f.content f.seed f.startWeek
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
                    , dialogue = []
                    , menu = Just homeMenu
                    , sprites = Sprites.empty
                    , meterPop = Nothing
                    , slotPops = []
                    , actors = Actors.init
                    , bubbles = []
                    , tRunMs = tRunEvery
                    }
                )
            , Cmd.none
            )



-- UPDATE


type Msg
    = Frame Float
    | Resized Int Int
    | PointerDown Float Float
    | VisibilityChanged Events.Visibility
    | KeyDown String
    | HintPressed
    | NewYear
    | KeepPotteringPressed
    | OpenMenu
    | CloseMenu
    | ShowPanel Panel
    | ImportTextChanged String
    | ImportSubmitted
    | SpriteLoaded Sprites.Sheet (Maybe Texture)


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


{-| A game in progress: its first story beats are queued for the week it starts in.
-}
begin : GameState -> Game -> Game
begin state game =
    let
        ( started, evs ) =
            Life.beats state
    in
    { game | state = started, dialogue = List.concatMap (eventDialogue started) evs }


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
            if game.menu /= Nothing then
                ( game, Cmd.none )

            else if not (List.isEmpty game.dialogue) then
                -- a tap moves the conversation on; it never plants or waters
                ( { game | dialogue = List.drop 1 game.dialogue }, Cmd.none )

            else if game.state.finished then
                ( game, Cmd.none )

            else
                pointer p game

        HintPressed ->
            hintPressed game

        SpriteLoaded sheet texture ->
            ( { game | sprites = Sprites.loaded sheet texture game.sprites }, Cmd.none )

        KeepPotteringPressed ->
            runActions [ KeepPottering ] game

        OpenMenu ->
            ( { game | menu = Just homeMenu, picker = Nothing }, Cmd.none )

        CloseMenu ->
            ( { game | menu = Nothing }, Cmd.none )

        ShowPanel panel ->
            ( { game | menu = Maybe.map (\m -> { m | panel = panel, note = "" }) game.menu }, Cmd.none )

        ImportTextChanged text ->
            ( { game | menu = Maybe.map (\m -> { m | importText = text }) game.menu }, Cmd.none )

        ImportSubmitted ->
            let
                text =
                    game.menu |> Maybe.map .importText |> Maybe.withDefault "" |> String.trim
            in
            case Save.decode game.state.content text of
                Ok state ->
                    ( begin state { game | menu = Nothing, dialogue = [], picker = Nothing, toast = Nothing }
                    , Ports.saveGame (Save.encode state)
                    )

                Err _ ->
                    ( { game
                        | menu =
                            Maybe.map (\m -> { m | note = "That code didn't work. Check it was copied whole." }) game.menu
                      }
                    , Cmd.none
                    )

        NewYear ->
            let
                state =
                    State.new game.state.content game.state.rng 1
            in
            ( begin state { game | picker = Nothing, toast = Nothing, dialogue = [] }
            , Ports.saveGame (Save.encode state)
            )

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
                    ( { game | picker = Nothing, menu = Nothing }, Cmd.none )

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

        meterPop =
            game.meterPop
                |> Maybe.map (\m -> { m | msLeft = m.msLeft - dt })
                |> Maybe.andThen
                    (\m ->
                        if m.msLeft <= 0 then
                            Nothing

                        else
                            Just m
                    )

        slotPops =
            game.slotPops
                |> List.map (\sp -> { sp | msLeft = sp.msLeft - dt })
                |> List.filter (\sp -> sp.msLeft > 0)

        visiting =
            List.member "son" game.state.lastCameo

        tRunMs =
            game.tRunMs - dt

        actors0 =
            game.actors

        actors =
            { actors0
                | c = Actors.tick dt actors0.c
                , t =
                    Actors.tick dt
                        (if visiting && tRunMs <= 0 then
                            Actors.runAround actors0.t

                         else
                            actors0.t
                        )
            }

        base =
            { game
                | toast = toast
                , meterPop = meterPop
                , slotPops = slotPops
                , actors = actors
                , tRunMs =
                    if tRunMs <= 0 then
                        tRunEvery

                    else
                        tRunMs
                , bubbles =
                    game.bubbles
                        |> List.map (\b -> { b | msLeft = b.msLeft - dt })
                        |> List.filter (\b -> b.msLeft > 0)
            }
    in
    if game.paused || game.hidden || game.menu /= Nothing || not (List.isEmpty game.dialogue) || game.state.finished then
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
        -- C walks over to the slot she is working on
        target =
            List.filterMap
                (\a ->
                    case a of
                        TapSlot i ->
                            Just i

                        Sow i _ ->
                            Just i

                        _ ->
                            Nothing
                )
                actions
                |> List.reverse
                |> List.head

        actors0 =
            game.actors

        walked =
            case target of
                Just i ->
                    { game | actors = { actors0 | c = Actors.walkTo i actors0.c } }

                Nothing ->
                    game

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
    afterEvents events { walked | state = state }


{-| Events out: toasts, saves and haptics read the list; they never change the sim.
-}
afterEvents : List GameEvent -> Game -> ( Game, Cmd Msg )
afterEvents events game =
    let
        cmds =
            List.filterMap (eventCmd game) events

        dialogue =
            game.dialogue ++ List.concatMap (eventDialogue game.state) events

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

        -- changes close together add up, so a busy moment reads as one number
        meterPop =
            if net == 0 then
                game.meterPop

            else
                case game.meterPop of
                    Just m ->
                        Just { delta = m.delta + net, msLeft = meterPopMs }

                    Nothing ->
                        Just { delta = net, msLeft = meterPopMs }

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

        visits =
            List.filterMap
                (\e ->
                    case e of
                        CameoVisited name line ->
                            case cameoId game.state name of
                                Just "son" ->
                                    Just ( "son", line )

                                Just "husband" ->
                                    Just ( "husband", line )

                                _ ->
                                    Nothing

                        _ ->
                            Nothing
                )
                events

        actors0 =
            game.actors

        actors =
            if List.any (\( who, _ ) -> who == "son") visits then
                { actors0 | t = Actors.runAround actors0.t }

            else
                actors0

        bubbles =
            List.map (\( who, line ) -> { who = who, text = line, msLeft = 4500 }) visits
                ++ List.filter (\b -> not (List.any (\( who, _ ) -> who == b.who) visits)) game.bubbles

        newPops =
            List.filterMap
                (\e ->
                    case e of
                        CropHarvested i _ v ->
                            Just { slot = i, text = signed v, good = True, msLeft = meterPopMs }

                        JobDone i _ ->
                            Just { slot = i, text = "done", good = True, msLeft = meterPopMs }

                        SlotCleared i ->
                            Just { slot = i, text = "cleared", good = True, msLeft = meterPopMs }

                        NotReadyYet i _ _ ->
                            Just { slot = i, text = "not yet", good = False, msLeft = meterPopMs }

                        _ ->
                            Nothing
                )
                events
    in
    ( { game
        | toast = toast
        , dialogue = dialogue
        , meterPop = meterPop
        , actors = actors
        , bubbles = bubbles
        , slotPops = newPops ++ List.filter (\sp -> not (List.any (\n -> n.slot == sp.slot) newPops)) game.slotPops
      }
    , Cmd.batch (save ++ cmds)
    )


tRunEvery : Float
tRunEvery =
    25000


cameoId : GameState -> String -> Maybe String
cameoId s name =
    s.content.cameos
        |> List.filter (\c -> c.name == name)
        |> List.head
        |> Maybe.map .id


{-| A speech bubble over T or E, wherever they are standing. -}
bubbleView : Float -> Game -> List (Html Msg)
bubbleView scale game =
    let
        px n =
            String.fromFloat (n * scale) ++ "px"

        one b =
            let
                a =
                    if b.who == "son" then
                        game.actors.t

                    else
                        game.actors.e

                tall =
                    if b.who == "son" then
                        14

                    else
                        24

                centre =
                    clamp 46 134 (a.x + 8)
            in
            div
                [ style "position" "absolute"
                , style "left" (px (centre - 45))
                , style "width" (px 90)
                , style "bottom" (px (toFloat Layout.canvasH - a.feet + tall + 3))
                , style "text-align" "center"
                , style "pointer-events" "none"
                ]
                [ div
                    [ style "display" "inline-block"
                    , style "background" "#f4ecd8"
                    , style "color" "#3c3024"
                    , style "border" (String.fromFloat scale ++ "px solid #3c3024")
                    , style "padding" (px 1.5 ++ " " ++ px 3)
                    , style "font" (String.fromFloat (6 * scale) ++ "px monospace")
                    , style "line-height" "1.2"
                    , style "opacity" (String.fromFloat (min 1 (b.msLeft / 400)))
                    ]
                    [ text b.text ]
                ]
    in
    List.map one game.bubbles


{-| The words floating up from slots, centred on the slot and rising as they fade. -}
slotPopView : Float -> Game -> List (Html Msg)
slotPopView scale game =
    let
        px n =
            String.fromFloat (n * scale) ++ "px"

        one sp =
            let
                r =
                    Layout.slotRect sp.slot

                age =
                    1 - sp.msLeft / meterPopMs
            in
            div
                [ style "position" "absolute"
                , style "left" (px (toFloat r.x - 8))
                , style "width" (px (toFloat r.w + 16))
                , style "top" (px (toFloat r.y + 4 - 14 * age))
                , style "text-align" "center"
                , style "font" ("bold " ++ String.fromFloat (7 * scale) ++ "px monospace")
                , style "color"
                    (if sp.good then
                        "#fff6c0"

                     else
                        "#e8e4d8"
                    )
                , style "text-shadow" "1px 1px 0 black"
                , style "opacity" (String.fromFloat (min 1 (2.5 * (1 - age))))
                , style "pointer-events" "none"
                ]
                [ text sp.text ]
    in
    List.map one game.slotPops


meterPopMs : Float
meterPopMs =
    1800


{-| "+2" in green or "-1" in red beside the meter, drifting up as it fades. -}
meterPopView : Float -> Game -> List (Html Msg)
meterPopView scale game =
    case game.meterPop of
        Just m ->
            let
                age =
                    1 - m.msLeft / meterPopMs

                px n =
                    String.fromFloat (n * scale) ++ "px"
            in
            [ div
                [ style "position" "absolute"
                , style "left" (px 102)
                , style "top" (px (9 - 6 * age))
                , style "font" ("bold " ++ String.fromFloat (8 * scale) ++ "px monospace")
                , style "color"
                    (if m.delta > 0 then
                        "#b8f07a"

                     else
                        "#ff8a7a"
                    )
                , style "text-shadow" "1px 1px 0 black"
                , style "opacity" (String.fromFloat (min 1 (2.5 * (1 - age))))
                , style "pointer-events" "none"
                ]
                [ text (signed m.delta) ]
            ]

        Nothing ->
            []


{-| Lines a game event puts in the conversation box.
-}
eventDialogue : GameState -> GameEvent -> List ( String, String )
eventDialogue s e =
    case e of
        BeatPlayed week ->
            s.content.story
                |> List.filter (\b -> b.week == week)
                |> List.concatMap .lines

        ShowJudged name line ->
            [ ( "Judge", name ++ ". " ++ line ) ]

        _ ->
            []


{-| The hint button: the most useful thing to do now, said by the old neighbour
in a toast, so the clock keeps running.
-}
hintPressed : Game -> ( Game, Cmd Msg )
hintPressed game =
    let
        s =
            game.state
    in
    case Life.topHint s of
        -- a hint is a toast, not a conversation: the garden keeps going
        Just h ->
            ( { game
                | state = { s | hintsSeen = h.id :: s.hintsSeen }
                , toast = Just { text = "Old neighbour: " ++ h.text, msLeft = 5000 }
              }
            , Cmd.none
            )

        Nothing ->
            ( { game | toast = Just { text = "Old neighbour: Nothing needs doing just now.", msLeft = 3000 } }
            , Cmd.none
            )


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
            if Dict.get id s.harvests == Just 1 then
                Just ("First harvest: " ++ plantName s id ++ "!")

            else
                Just ("Picked: " ++ plantName s id)

        NotReadyYet _ id w ->
            Just
                (plantName s id
                    ++ ": not ready yet, "
                    ++ (if w > 12 then
                            "a good while to go"

                        else if w == 1 then
                            "about a week to go"

                        else
                            "about " ++ String.fromInt w ++ " weeks to go"
                       )
                )

        NothingToPick _ ->
            Just "Nothing to pick here. Use Seeds to sow."

        SlotCleared _ ->
            Just "Cleared. Ready to sow again."

        CameoVisited name line ->
            case cameoId s name of
                -- T and E say theirs in a bubble over their heads
                Just "son" ->
                    Nothing

                Just "husband" ->
                    Nothing

                _ ->
                    Just (name ++ ": " ++ line)

        JobDone _ id ->
            Just ("Job done on the " ++ String.toLower (plantName s id))

        HintGiven text ->
            Just ("Old neighbour: " ++ text)

        PresentGiven text ->
            Just text

        CakeOut ->
            Just "There's a cake on the bench"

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
            (Canvas.toHtmlWith
                { width = Layout.canvasW
                , height = Layout.canvasH
                , textures = Sprites.sources SpriteLoaded
                }
                [ style "display" "block"
                , style "width" (px Layout.canvasW)
                , style "height" (px Layout.canvasH)
                , style "image-rendering" "pixelated"
                , Html.Events.on "pointerdown"
                    (D.map2 PointerDown (D.field "offsetX" D.float) (D.field "offsetY" D.float))
                ]
                (Scene.view game.sprites (Actors.figures game.state.lastCameo game.actors) game.picker game.state)
                :: toast
                ++ meterPopView scale game
                ++ slotPopView scale game
                ++ bubbleView scale game
                ++ dialogueBox scale game
                ++ hintButton scale game
                ++ menuButton scale game
                ++ endingCard scale game
                ++ menuScreen scale game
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


{-| The conversation box, at the top of the garden. A tap moves it on.
-}
dialogueBox : Float -> Game -> List (Html Msg)
dialogueBox scale game =
    case List.head game.dialogue of
        Just ( speaker, line ) ->
            [ div
                [ style "position" "absolute"
                , style "left" (String.fromFloat (6 * scale) ++ "px")
                , style "right" (String.fromFloat (6 * scale) ++ "px")
                , style "top" (String.fromFloat (40 * scale) ++ "px")
                , style "padding" (String.fromFloat (5 * scale) ++ "px")
                , style "background" "rgba(20, 24, 32, 0.92)"
                , style "border" (String.fromFloat (scale) ++ "px solid white")
                , style "color" "white"
                , style "font" (String.fromFloat (7 * scale) ++ "px monospace")
                , style "pointer-events" "none"
                ]
                [ div [ style "font-weight" "bold" ] [ text speaker ]
                , div [ style "margin-top" (String.fromFloat (2 * scale) ++ "px") ] [ text line ]
                , div
                    [ style "text-align" "right"
                    , style "font-size" (String.fromFloat (5 * scale) ++ "px")
                    , style "margin-top" (String.fromFloat (3 * scale) ++ "px")
                    ]
                    [ text "tap to go on" ]
                ]
            ]

        Nothing ->
            []


{-| A small button for the hint, on the right of the patio, clear of the top band.
-}
hintButton : Float -> Game -> List (Html Msg)
hintButton scale game =
    if game.state.finished || game.menu /= Nothing || not (List.isEmpty game.dialogue) then
        []

    else
        [ Html.button
            [ style "position" "absolute"
            , style "right" (String.fromFloat (6 * scale) ++ "px")
            , style "top" (String.fromFloat (toFloat (Layout.patio.y + 8) * scale) ++ "px")
            , style "font" (String.fromFloat (6 * scale) ++ "px monospace")
            , style "padding" (String.fromFloat (2 * scale) ++ "px " ++ String.fromFloat (4 * scale) ++ "px")
            , style "background" "#f4f0d8"
            , style "border" "none"
            , Html.Events.onClick HintPressed
            ]
            [ text "Hint" ]
        ]


{-| The year's end: the scrapbook captions, the Show, and the closing card.
-}
endingCard : Float -> Game -> List (Html Msg)
endingCard scale game =
    let
        s =
            game.state

        captions =
            s.content.story
                |> List.filter (\b -> List.member b.week s.beatsDone && b.caption /= "")
                |> List.map .caption

        showLine =
            case s.rosette of
                Just name ->
                    "Garden Show: " ++ name

                Nothing ->
                    ""

        size n =
            String.fromFloat (n * scale) ++ "px"
    in
    if not s.finished then
        []

    else
        [ div
            [ style "position" "absolute"
            , style "inset" "0"
            , style "background" "rgba(10, 16, 24, 0.94)"
            , style "color" "white"
            , style "font" ("bold " ++ size 9 ++ " monospace")
            , style "padding" (size 10)
            , style "overflow" "auto"
            , style "text-align" "center"
            ]
            [ div [] [ text "17 October" ]
            , div [ style "font" ("normal " ++ size 7 ++ " monospace"), style "margin-top" (size 8) ]
                [ text (String.join "  ·  " captions) ]
            , div [ style "font" ("normal " ++ size 7 ++ " monospace"), style "margin-top" (size 8) ]
                [ text showLine ]
            , div [ style "font" ("normal " ++ size 7 ++ " monospace"), style "margin-top" (size 10) ]
                [ text s.content.show.closing ]
            , Html.button
                [ style "font" ("bold " ++ size 7 ++ " monospace")
                , style "margin-top" (size 14)
                , style "padding" (size 4)
                , Html.Events.onClick KeepPotteringPressed
                ]
                [ text "Keep pottering" ]
            , Html.button
                [ style "font" ("bold " ++ size 7 ++ " monospace")
                , style "margin-top" (size 8)
                , style "padding" (size 4)
                , Html.Events.onClick NewYear
                ]
                [ text "Start a new year" ]
            ]
        ]


{-| The button that opens the menu, on the left of the patio.
-}
menuButton : Float -> Game -> List (Html Msg)
menuButton scale game =
    if game.state.finished || game.menu /= Nothing || not (List.isEmpty game.dialogue) then
        []

    else
        [ Html.button
            [ style "position" "absolute"
            , style "left" (String.fromFloat (6 * scale) ++ "px")
            , style "top" (String.fromFloat (toFloat (Layout.patio.y + 8) * scale) ++ "px")
            , style "font" (String.fromFloat (6 * scale) ++ "px monospace")
            , style "padding" (String.fromFloat (2 * scale) ++ "px " ++ String.fromFloat (4 * scale) ++ "px")
            , style "background" "#f4f0d8"
            , style "border" "none"
            , Html.Events.onClick OpenMenu
            ]
            [ text "Menu" ]
        ]


{-| The title screen and pause menu: carry on, or move the garden to another
phone as a text code (no accounts, no network).
-}
menuScreen : Float -> Game -> List (Html Msg)
menuScreen scale game =
    let
        size n =
            String.fromFloat (n * scale) ++ "px"

        button msg label =
            Html.button
                [ style "display" "block"
                , style "margin" (size 6 ++ " auto 0")
                , style "width" (size 120)
                , style "font" ("bold " ++ size 7 ++ " monospace")
                , style "padding" (size 4)
                , Html.Events.onClick msg
                ]
                [ text label ]

        small t =
            div [ style "font" ("normal " ++ size 6 ++ " monospace"), style "margin-top" (size 6) ] [ text t ]

        codeBox attrs =
            Html.textarea
                ([ style "display" "block"
                 , style "width" "100%"
                 , style "box-sizing" "border-box"
                 , style "height" (size 90)
                 , style "margin-top" (size 6)
                 , style "font" (size 4 ++ " monospace")
                 ]
                    ++ attrs
                )
                []

        -- nothing planted and no time passed: a garden that hasn't started yet
        isNew =
            game.state.tick == 0 && List.all ((==) Empty) game.state.slots
    in
    case game.menu of
        Nothing ->
            []

        Just m ->
            [ div
                [ style "position" "absolute"
                , style "inset" "0"
                , style "background" "rgba(20, 30, 22, 0.96)"
                , style "color" "white"
                , style "font" ("bold " ++ size 9 ++ " monospace")
                , style "padding" (size 10)
                , style "overflow" "auto"
                , style "text-align" "center"
                ]
                (case m.panel of
                    Home ->
                        [ div [ style "margin-top" (size 40), style "font-size" (size 14) ] [ text "Pixel Garden" ]
                        , div [ style "font" ("normal " ++ size 7 ++ " monospace") ] [ text "Irish Edition" ]
                        , div [ style "height" (size 30) ] []
                        , button CloseMenu
                            (if isNew then
                                "Begin the year"

                             else
                                "Carry on"
                            )
                        , button (ShowPanel Export) "Move to another phone"
                        , button (ShowPanel Import) "Bring a garden here"
                        ]

                    Export ->
                        [ div [] [ text "Move to another phone" ]
                        , small "Copy all of this text and paste it on the other phone, under \"Bring a garden here\"."
                        , codeBox [ Html.Attributes.readonly True, Html.Attributes.value (Save.encode game.state) ]
                        , button (ShowPanel Home) "Back"
                        ]

                    Import ->
                        [ div [] [ text "Bring a garden here" ]
                        , small "Paste the text from the other phone. This replaces the garden on this phone."
                        , codeBox [ Html.Attributes.value m.importText, Html.Events.onInput ImportTextChanged ]
                        , small m.note
                        , button ImportSubmitted "Load this garden"
                        , button (ShowPanel Home) "Back"
                        ]
                )
            ]
