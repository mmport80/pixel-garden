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
import Sim.State as State exposing (Action(..), GameEvent(..), GameState, Job(..), Slot(..))
import Sim.Step as Step
import Sim.Weather as Weather
import Sim.Plants as Plants
import Ui.Actors as Actors exposing (Actors)
import Ui.Fx as Fx
import Ui.Layout as Layout
import Ui.Sound as Sound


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

    -- jobs she has tapped, waiting for C; jobs tapped after dark, for the morning;
    -- the one C is on; effects; dusk (ms since the light went); the night
    , queue : List Queued
    , tomorrow : List Queued
    , dusk : Maybe Float
    , work : Maybe Work
    , particles : List Fx.Particle
    , night : Maybe Float
    , endWeekAfter : Bool
    , basketMs : Float

    -- milliseconds since start, wrapped each hour, for idle animation and weather
    , clock : Float

    -- milliseconds since the year ended, for the birthday confetti and the card
    , endMs : Float

    -- sound: the switch, and what was last asked of the player so it changes only when needed
    , soundOn : Bool
    , track : String
    , ambience : ( Float, Float )
    , robinAt : Int
    }


type alias Queued =
    { slot : Int, action : Action, job : Job }


type Work
    = Walking Queued
    | Doing Queued Float


type alias Bubble =
    { who : String, text : String, msLeft : Float }


type alias SlotPop =
    { slot : Int, text : String, good : Bool, msLeft : Float }


type Panel
    = Home
    | ConfirmNew
    | Phones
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
                    , queue = []
                    , tomorrow = []
                    , dusk = Nothing
                    , work = Nothing
                    , particles = []
                    , night = Nothing
                    , endWeekAfter = False
                    , basketMs = 0
                    , clock = 0
                    , endMs = 0
                    , soundOn = D.decodeValue (D.field "soundOn" D.bool) value |> Result.withDefault True
                    , track = ""
                    , ambience = ( 0, 0 )
                    , robinAt = 0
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
    | ToggleSound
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
            ( { game | menu = Just homeMenu, picker = Nothing }, Sound.sfx "tick" )

        CloseMenu ->
            ( { game | menu = Nothing }, Sound.sfx "tick" )

        ShowPanel panel ->
            ( { game | menu = Maybe.map (\m -> { m | panel = panel, note = "" }) game.menu }, Sound.sfx "tick" )

        ToggleSound ->
            ( { game | soundOn = not game.soundOn }, Cmd.batch [ Sound.enabled (not game.soundOn), Sound.sfx "tick" ] )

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
            ( begin state { game | picker = Nothing, toast = Nothing, dialogue = [], menu = Nothing }
            , Ports.saveGame (Save.encode state)
            )

        VisibilityChanged Events.Hidden ->
            ( { game | hidden = True, accumulator = 0 }
            , Cmd.batch [ Ports.saveGame (Save.encode game.state), Sound.suspended True ]
            )

        VisibilityChanged Events.Visible ->
            ( { game | hidden = False }, Sound.suspended False )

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

                "n" ->
                    pressNextWeek game

                "+" ->
                    if game.dev then
                        ( { game | speed = nextSpeed game.speed }, Cmd.none )

                    else
                        ( game, Cmd.none )

                "Escape" ->
                    ( { game | picker = Nothing, menu = Nothing }, Cmd.none )

                -- dev only: cycle the weather, and bring the cat, to check how they look
                "w" ->
                    if game.dev then
                        let
                            st =
                                game.state

                            next =
                                case st.weather of
                                    Weather.Sunny ->
                                        Weather.Drizzle

                                    Weather.Drizzle ->
                                        Weather.HeavyRain

                                    Weather.HeavyRain ->
                                        Weather.Gale

                                    Weather.Gale ->
                                        Weather.Snow

                                    Weather.Snow ->
                                        Weather.Frost

                                    Weather.Frost ->
                                        Weather.Sunny
                        in
                        ( { game | state = { st | weather = next } }, Cmd.none )

                    else
                        ( game, Cmd.none )

                "c" ->
                    if game.dev then
                        let
                            st =
                                game.state
                        in
                        ( { game | state = { st | lastCameo = "cat" :: st.lastCameo } }, Cmd.none )

                    else
                        ( game, Cmd.none )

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
    if game.night /= Nothing then
        ( game, Cmd.none )

    else
        case game.picker of
            Just slot ->
                case pickedCrop p game.state of
                    Just plantId ->
                        queueJob { slot = slot, action = Sow slot plantId, job = SowJob } { game | picker = Nothing }

                    Nothing ->
                        ( { game | picker = Nothing }, Cmd.none )

            Nothing ->
                if Layout.hit Layout.nextWeekButton p then
                    pressNextWeek game

                else
                    case slotAt p of
                        Nothing ->
                            ( game, Cmd.none )

                        Just i ->
                            tapSlot i game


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
                , particles =
                    Fx.tick dt game.particles
                        ++ (if game.state.finished && List.length game.particles < 70 then
                                Fx.confetti (floor (game.endMs / 700))

                            else
                                []
                           )
                , endMs =
                    if game.state.finished then
                        game.endMs + dt

                    else
                        0
                , basketMs = max 0 (game.basketMs - dt)
                , clock =
                    if game.clock + dt > 3600000 then
                        game.clock + dt - 3600000

                    else
                        game.clock + dt
            }
    in
    (if game.paused || game.hidden || game.menu /= Nothing || game.state.finished then
        ( base, Cmd.none )

     else
        base |> nightStep dt |> andThen (work dt)
    )
        |> andThen audioSync


andThen : (Game -> ( Game, Cmd Msg )) -> ( Game, Cmd Msg ) -> ( Game, Cmd Msg )
andThen f ( game, cmd ) =
    let
        ( game2, cmd2 ) =
            f game
    in
    ( game2, Cmd.batch [ cmd, cmd2 ] )



-- JOBS AND THE NIGHT (docs/04-core-loop.md)


{-| How long C spends doing a job once she is there; the garden changes at the end. -}
doingMs : Float
doingMs =
    750


{-| Daylight already promised to queued jobs and the one in hand. -}
reserved : Game -> Int
reserved game =
    List.length game.queue
        + (case game.work of
            Just _ ->
                1

            Nothing ->
                0
          )


{-| C works through the queue: walk to the slot, do the job (particles while she
kneels), and only then does the simulation change.
-}
work : Float -> Game -> ( Game, Cmd Msg )
work dt game =
    let
        actors0 =
            game.actors
    in
    case game.work of
        Nothing ->
            case game.queue of
                q :: rest ->
                    ( { game | work = Just (Walking q), queue = rest, actors = { actors0 | c = Actors.walkTo q.slot actors0.c } }, Cmd.none )

                [] ->
                    if game.night /= Nothing then
                        ( game, Cmd.none )

                    else if game.endWeekAfter then
                        ( startNight { game | endWeekAfter = False }, Cmd.none )

                    else if game.state.daylight <= 0 then
                        -- the light has gone: dusk settles, then the night comes by itself
                        case game.dusk of
                            Just ms ->
                                if ms + dt >= duskMs then
                                    ( startNight game, Cmd.none )

                                else
                                    ( { game | dusk = Just (ms + dt) }, Cmd.none )

                            Nothing ->
                                ( { game | dusk = Just 0 }, Cmd.none )

                    else
                        ( game, Cmd.none )

        Just (Walking q) ->
            if List.isEmpty actors0.c.route then
                let
                    c =
                        actors0.c

                    hand =
                        ( c.x + 12, c.feet - 10 )

                    produce =
                        List.drop q.slot game.state.slots
                            |> List.head
                            |> Maybe.andThen
                                (\slot ->
                                    case slot of
                                        Occupied ps ->
                                            Content.plantById ps.plant game.state.content |> Maybe.map .colour

                                        _ ->
                                            Nothing
                                )
                            |> Maybe.withDefault (Color.rgb255 0xE0 0x60 0x40)

                    fx =
                        Fx.forJob q.job q.slot hand produce
                            ++ (if q.job == HarvestJob then
                                    Fx.forHarvestLanding

                                else
                                    []
                               )
                in
                ( { game
                    | work = Just (Doing q doingMs)
                    , actors = { actors0 | c = { c | kneelMs = doingMs, restMs = 1600 } }
                    , particles = game.particles ++ fx
                    , basketMs =
                        if q.job == HarvestJob then
                            1300

                        else
                            game.basketMs
                  }
                , Sound.sfx (jobSound q.job)
                )

            else
                ( game, Cmd.none )

        Just (Doing q ms) ->
            if ms - dt <= 0 then
                runActions [ q.action ] { game | work = Nothing }

            else
                ( { game | work = Just (Doing q (ms - dt)) }, Cmd.none )


startNight : Game -> Game
startNight game =
    { game | night = Just 0, picker = Nothing, endWeekAfter = False }


{-| How long dusk lingers after the last job before the night falls. -}
duskMs : Float
duskMs =
    1400


{-| How far through the day it is, 0 at dawn to 1 when the light is spent, and how
deep the dusk is (0 to 1); both for the light over the garden.
-}
dayLight : Game -> { gone : Float, dusk : Float }
dayLight game =
    let
        total =
            (Step.currentSeason game.state).daylight

        left =
            game.state.daylight - reserved game
    in
    { gone = 1 - toFloat (max 0 left) / toFloat (max 1 total)
    , dusk =
        case ( game.night, game.dusk ) of
            ( Just t, Just _ ) ->
                if t < nightTurnMs then
                    1

                else
                    0

            ( Just t, Nothing ) ->
                if t < nightTurnMs then
                    t / nightTurnMs

                else
                    0

            ( Nothing, Just ms ) ->
                min 1 (ms / duskMs)

            ( Nothing, Nothing ) ->
                0
    }


{-| A job joins C's list, or, once the light has gone, waits for the morning. -}
queueJob : Queued -> Game -> ( Game, Cmd Msg )
queueJob q game =
    if game.state.daylight - reserved game <= 0 then
        ( { game
            | tomorrow = game.tomorrow ++ [ q ]
            , toast = Just { text = "It's getting dark. C will do that first thing tomorrow.", msLeft = 2500 }
          }
        , Cmd.none
        )

    else
        ( { game | queue = game.queue ++ [ q ] }, Cmd.none )


{-| The night between weeks: dark by 0.9 s, when the week turns under cover of it;
dawn by 2.6 s. Plants that grew sparkle at dawn, and rain falls if the week is wet.
-}
nightStep : Float -> Game -> ( Game, Cmd Msg )
nightStep dt game =
    case game.night of
        Nothing ->
            ( game, Cmd.none )

        Just t ->
            let
                t2 =
                    t + dt
            in
            if t < nightTurnMs && t2 >= nightTurnMs then
                let
                    stages s =
                        List.map
                            (\slot ->
                                case slot of
                                    Occupied ps ->
                                        Content.plantById ps.plant s.content |> Maybe.map (\p -> Plants.stage p ps.points)

                                    _ ->
                                        Nothing
                            )
                            s.slots

                    before =
                        stages game.state

                    ( turned, cmd ) =
                        runActions [ EndWeek ] { game | night = Just t2 }

                    grown =
                        List.map2 (/=) before (stages turned.state)
                            |> List.indexedMap Tuple.pair
                            |> List.filter (\( i, changed ) -> changed && (List.drop i turned.state.slots |> List.head |> Maybe.map ((/=) Empty) |> Maybe.withDefault False))
                            |> List.map Tuple.first

                    wet =
                        case turned.state.weather of
                            Weather.HeavyRain ->
                                Fx.rain 1.5

                            Weather.Drizzle ->
                                Fx.rain 0.7

                            _ ->
                                []
                in
                ( { turned | particles = turned.particles ++ wet ++ List.concatMap (Fx.forGrowth 700) grown }, cmd )

            else if t2 >= nightEndMs then
                -- morning: C starts on what she asked for after dark
                ( { game | night = Nothing, dusk = Nothing, queue = game.queue ++ game.tomorrow, tomorrow = [] }, Cmd.none )

            else
                ( { game | night = Just t2 }, Cmd.none )


nightTurnMs : Float
nightTurnMs =
    900


nightEndMs : Float
nightEndMs =
    2600


darkness : Game -> Float
darkness game =
    case game.night of
        Just t ->
            if t < nightTurnMs then
                t / nightTurnMs

            else if t < 1300 then
                1

            else
                max 0 (1 - (t - 1300) / (nightEndMs - 1300))

        Nothing ->
            0


pressNextWeek : Game -> ( Game, Cmd Msg )
pressNextWeek game =
    if game.night /= Nothing then
        ( game, Cmd.none )

    else if game.work /= Nothing || not (List.isEmpty game.queue) then
        ( { game | endWeekAfter = True, toast = Just { text = "Next week, once C has finished.", msLeft = 2500 } }, Cmd.none )

    else
        ( startNight game, Cmd.none )


{-| A tap on a slot: queue the job it needs most, open the seed picker for an empty
slot, or say kindly why there is nothing to do.
-}
tapSlot : Int -> Game -> ( Game, Cmd Msg )
tapSlot i game =
    let
        s =
            game.state

        say text =
            ( { game | toast = Just { text = text, msLeft = 2500 } }, Cmd.none )
    in
    case Step.nextJob s i of
        Just job ->
            if List.any (\q -> q.slot == i) game.tomorrow then
                say "C has that down for first thing tomorrow."

            else if job == SowJob then
                ( { game | picker = Just i }, Cmd.none )

            else
                queueJob { slot = i, action = Tend i, job = job } game

        Nothing ->
            case List.drop i s.slots |> List.head of
                Just (Occupied ps) ->
                    case Content.plantById ps.plant s.content of
                        Just plant ->
                            let
                                w =
                                    Step.weeksToReady i ps plant s
                            in
                            say
                                (plant.name
                                    ++ ": doing nicely"
                                    ++ (if w > 12 then
                                            "."

                                        else if w <= 1 then
                                            ", ready in about a week."

                                        else
                                            ", about " ++ String.fromInt w ++ " weeks to go."
                                       )
                                )

                        Nothing ->
                            ( game, Cmd.none )

                _ ->
                    ( game, Cmd.none )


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

        -- T runs a happy lap when one of his requests comes true
        tCheers =
            List.any
                (\e ->
                    case e of
                        RequestMet id ->
                            Maybe.map .who (requestById game.state id) == Just "son"

                        _ ->
                            False
                )
                events

        actors =
            if tCheers || List.any (\( who, _ ) -> who == "son") visits then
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


requestById : GameState -> String -> Maybe Content.Request
requestById s id =
    List.filter (\r -> r.id == id) s.content.requests |> List.head


{-| Open requests, pinned as notes on the patio wall by the Menu button. -}
notesView : Float -> Game -> List (Html Msg)
notesView scale game =
    let
        px n =
            String.fromFloat (n * scale) ++ "px"

        notes =
            List.filterMap (requestById game.state) game.state.requestsOpen
    in
    if List.isEmpty notes || game.menu /= Nothing then
        []

    else
        [ div
            [ style "position" "absolute"
            , style "left" (px 4)
            , style "top" (px (toFloat Layout.patio.y + 22))
            , style "width" (px 52)
            , style "pointer-events" "none"
            ]
            (List.map
                (\r ->
                    div
                        [ style "background" "#f4ecd8"
                        , style "color" "#3c3024"
                        , style "border-left" (px 2 ++ " solid #d0703a")
                        , style "padding" (px 1 ++ " " ++ px 2)
                        , style "margin-bottom" (px 1)
                        , style "font" (String.fromFloat (5 * scale) ++ "px monospace")
                        , style "line-height" "1.15"
                        , style "box-shadow" (px 1 ++ " " ++ px 1 ++ " 0 rgba(0,0,0,0.3)")
                        ]
                        [ text r.note ]
                )
                notes
            )
        ]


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

        RequestAsked id ->
            requestById s id |> Maybe.map (\r -> [ ( r.speaker, r.ask ) ]) |> Maybe.withDefault []

        RequestMet id ->
            requestById s id |> Maybe.map (\r -> [ ( r.speaker, r.thanks ) ]) |> Maybe.withDefault []

        _ ->
            []


{-| The hint button: the most useful thing to do now, said by Sean, the old neighbour
in a toast, so the clock keeps running.
-}
hintPressed : Game -> ( Game, Cmd Msg )
hintPressed game =
    let
        s =
            game.state
    in
    -- a hint is a toast, not a conversation: the garden keeps going
    case ( Life.topHint s, Step.helpfulHint s ) of
        ( Just h, _ ) ->
            ( { game
                | state = { s | hintsSeen = h.id :: s.hintsSeen }
                , toast = Just { text = "Sean: " ++ h.text, msLeft = 5000 }
              }
            , Cmd.none
            )

        ( Nothing, Just text ) ->
            ( { game | toast = Just { text = "Sean: " ++ text, msLeft = 5000 } }, Cmd.none )

        ( Nothing, Nothing ) ->
            ( game, Cmd.none )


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
eventCmd game e =
    case e of
        CropHarvested _ _ _ ->
            Just (Ports.vibrate 10)

        _ ->
            eventSound game.state e


{-| The sound C makes doing a job, as she kneels to it. -}
jobSound : Job -> String
jobSound job =
    case job of
        HarvestJob ->
            "harvest"

        ClearJob ->
            "dig"

        SlugJob ->
            "slug"

        WeedJob ->
            "weed"

        TendJob _ ->
            "tend"

        CoverJob ->
            "cover"

        UncoverJob ->
            "cover"

        WaterJob ->
            "water"

        SowJob ->
            "sow"


{-| Sounds for what happens in the garden; job sounds play as C kneels (jobSound). -}
eventSound : GameState -> GameEvent -> Maybe (Cmd Msg)
eventSound s e =
    case e of
        PlantSprouted _ _ ->
            Just (Sound.sfx "sprout")

        PlantDrooped _ _ ->
            Just (Sound.sfx "droop")

        PlantDied _ _ State.Frosted ->
            Just (Sound.sfx "frost")

        PlantDied _ _ _ ->
            Just (Sound.sfx "thud")

        PlantFlattened _ _ ->
            Just (Sound.sfx "thud")

        NotReadyYet _ _ _ ->
            Just (Sound.sfx "nope")

        NothingToPick _ ->
            Just (Sound.sfx "nope")

        NothingToDo _ ->
            Just (Sound.sfx "nope")

        NoDaylight ->
            Just (Sound.sfx "nope")

        RequestMet _ ->
            Just (Sound.sfx "cheer")

        PresentGiven _ ->
            Just (Sound.sfx "cheer")

        CameoVisited name _ ->
            case cameoId s name of
                Just "cat" ->
                    Just (Sound.sfx "meow")

                Just "neighbour" ->
                    Just (Sound.sfx "hup")

                _ ->
                    Nothing

        BeatPlayed week ->
            s.content.story
                |> List.filter (\b -> b.week == week && b.cue /= "")
                |> List.head
                |> Maybe.map (.cue >> Sound.cue)

        _ ->
            Nothing


{-| Keep the player in step with the game: the track for where she is in the year,
rain or wind for the week's weather, and the robin singing now and then by day.
-}
audioSync : Game -> ( Game, Cmd Msg )
audioSync game =
    let
        s =
            game.state

        track =
            if s.finished then
                "party"

            else if game.menu /= Nothing && isNewGarden game then
                "title"

            else
                (Step.currentSeason s).music

        ambience =
            if s.finished || game.menu /= Nothing then
                ( 0, 0 )

            else
                case s.weather of
                    Weather.HeavyRain ->
                        ( 0.9, 0.15 )

                    Weather.Drizzle ->
                        ( 0.45, 0 )

                    Weather.Gale ->
                        ( 0.1, 1 )

                    Weather.Snow ->
                        ( 0, 0.3 )

                    _ ->
                        ( 0, 0 )

        robin =
            floor (game.clock / 17000)

        sings =
            robin /= game.robinAt && game.night == Nothing && game.menu == Nothing && s.weather /= Weather.HeavyRain && s.weather /= Weather.Gale
    in
    ( { game | track = track, ambience = ambience, robinAt = robin }
    , Cmd.batch
        ((if track /= game.track then
            [ Sound.music track ]

          else
            []
         )
            ++ (if ambience /= game.ambience then
                    [ Sound.ambience ambience ]

                else
                    []
               )
            ++ (if sings then
                    [ Sound.sfx "robin" ]

                else
                    []
               )
        )
    )


{-| Nothing planted and no time passed: a garden that hasn't started yet. -}
isNewGarden : Game -> Bool
isNewGarden game =
    game.state.tick == 0 && List.all ((==) Empty) game.state.slots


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

        Weeded _ "" ->
            Just "Weeds pulled, onto the compost"

        Weeded _ id ->
            Just ("Weeds out of the " ++ String.toLower (plantName s id) ++ ", onto the compost")

        SlugsPicked _ id ->
            Just ("Slugs off the " ++ String.toLower (plantName s id) ++ ", over the wall")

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
            let
                pick =
                    Content.plantById id s.content |> Maybe.map .pick |> Maybe.withDefault "pick"
            in
            case ( Dict.get id s.harvests == Just 1, pick ) of
                ( True, "pick" ) ->
                    Just ("First harvest: " ++ plantName s id ++ "!")

                ( True, _ ) ->
                    Just ("First flowers: " ++ plantName s id ++ "!")

                ( False, "cut" ) ->
                    Just ("Cut: " ++ plantName s id)

                ( False, "deadhead" ) ->
                    Just ("Deadheaded: " ++ plantName s id)

                ( False, _ ) ->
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
            Just ("Sean: " ++ text)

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
                (Scene.view game.sprites
                    { people = Actors.figures game.state.lastCameo game.actors
                    , particles = game.particles
                    , queued =
                        List.map .slot (game.queue ++ game.tomorrow)
                            ++ (case game.work of
                                    Just (Walking q) ->
                                        [ q.slot ]

                                    Just (Doing q _) ->
                                        [ q.slot ]

                                    Nothing ->
                                        []
                               )
                    , reserved = reserved game
                    , night =
                        if game.state.finished then
                            0

                        else
                            darkness game
                    , day =
                        if game.state.finished then
                            { gone = 0, dusk = 0 }

                        else
                            dayLight game
                    , basketBounce = game.basketMs > 0 && game.basketMs < 300
                    , clock = game.clock
                    }
                    game.picker
                    game.state
                )
                :: toast
                ++ meterPopView scale game
                ++ slotPopView scale game
                ++ bubbleView scale game
                ++ notesView scale game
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
    if game.state.finished || game.menu /= Nothing || game.picker /= Nothing || not (List.isEmpty game.dialogue) then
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

        -- the party plays for a few seconds, then the card fades in over it
        shown =
            clamp 0 1 ((game.endMs - 4000) / 1500)
    in
    if not s.finished || shown <= 0 then
        []

    else
        [ div
            [ style "position" "absolute"
            , style "inset" (size 72 ++ " 0 0 0")
            , style "opacity" (String.fromFloat shown)
            , style "background" "rgba(10, 16, 24, 0.82)"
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


{-| A small underlined text button for the less-used menu choices. -}
quietLink : String -> Msg -> String -> Html Msg
quietLink fontSize msg label =
    Html.button
        [ style "background" "none"
        , style "border" "none"
        , style "color" "#c8d8c0"
        , style "text-decoration" "underline"
        , style "font" ("normal " ++ fontSize ++ " monospace")
        , style "padding" "0.5em"
        , Html.Events.onClick msg
        ]
        [ text label ]


{-| The button that opens the menu, on the left of the patio.
-}
menuButton : Float -> Game -> List (Html Msg)
menuButton scale game =
    if game.state.finished || game.menu /= Nothing || game.picker /= Nothing || not (List.isEmpty game.dialogue) then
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

        isNew =
            isNewGarden game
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
                        ]
                            ++ (if isNew then
                                    [ button CloseMenu "New game" ]

                                else
                                    [ button CloseMenu "Carry on", button (ShowPanel ConfirmNew) "New game" ]
                               )
                            ++ [ div [ style "height" (size 40) ] []
                               , quietLink (size 6) ToggleSound
                                    (if game.soundOn then
                                        "Sound: on"

                                     else
                                        "Sound: off"
                                    )
                               , div [] []
                               , quietLink (size 6) (ShowPanel Phones) "Moving to a new phone?"
                               ]

                    ConfirmNew ->
                        [ div [ style "margin-top" (size 40) ] [ text "Start a new garden?" ]
                        , small "This clears the garden on this phone and starts again on 1 November."
                        , button NewYear "Yes, start again"
                        , button (ShowPanel Home) "Back"
                        ]

                    Phones ->
                        [ div [ style "margin-top" (size 30) ] [ text "Moving to a new phone" ]
                        , small "On the old phone, copy the garden. On the new phone, paste it in."
                        , button (ShowPanel Export) "Copy this garden"
                        , button (ShowPanel Import) "Paste a garden here"
                        , button (ShowPanel Home) "Back"
                        ]

                    Export ->
                        [ div [] [ text "Move to another phone" ]
                        , small "Copy all of this text and paste it on the other phone, under \"Paste a garden here\"."
                        , codeBox [ Html.Attributes.readonly True, Html.Attributes.value (Save.encode game.state) ]
                        , button (ShowPanel Phones) "Back"
                        ]

                    Import ->
                        [ div [] [ text "Bring a garden here" ]
                        , small "Paste the text from the other phone. This replaces the garden on this phone."
                        , codeBox [ Html.Attributes.value m.importText, Html.Events.onInput ImportTextChanged ]
                        , small m.note
                        , button ImportSubmitted "Load this garden"
                        , button (ShowPanel Phones) "Back"
                        ]
                )
            ]
