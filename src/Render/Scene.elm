module Render.Scene exposing (Overlay, skyColour, view)

{-| Draws the garden. Plants, soil and the family come from the generated sprite
sheets (`Render.Sprites`); until a sheet has loaded, that part is drawn with flat
rectangles. Season colours come from `content/palettes.json`.
-}

import Canvas exposing (Renderable, rect, shapes, texture)
import Canvas.Settings exposing (fill)
import Color exposing (Color)
import Dict
import Content exposing (Palette)
import Render.Font as Font
import Render.Sprites as Sprites exposing (Sprites)
import Sim.Calendar as Calendar
import Sim.Garden as Garden exposing (Place(..))
import Sim.Jobs as Jobs
import Sim.Plants as Plants
import Sim.State exposing (..)
import Sim.Step as Step
import Sim.Weather as Weather exposing (Weather(..))
import Ui.Actors exposing (Figure)
import Ui.Fx exposing (Particle)
import Ui.Layout as Layout


palette : GameState -> Palette
palette s =
    Content.paletteFor (Step.currentSeason s).id s.content


skyColour : GameState -> Color
skyColour s =
    (palette s).sky


{-| What the UI adds over the garden: the family, particles, the slots with jobs
queued, the daylight those jobs have taken, how far the day has gone and how deep
the dusk is (0 to 1), how dark the night is (0 to 1), and whether the basket is bouncing.
-}
type alias Overlay =
    { people : List Figure
    , particles : List Particle
    , queued : List Int
    , reserved : Int
    , night : Float
    , day : { gone : Float, dusk : Float }
    , basketBounce : Bool
    , clock : Float
    }


view : Sprites -> Overlay -> Maybe Int -> GameState -> List Renderable
view sprites overlay picker s =
    List.concat
        [ background sprites s
        , List.indexedMap (slotView sprites overlay.clock s) s.slots |> List.concat
        , critters sprites overlay.clock s
        , jobIcons sprites overlay s
        , family sprites overlay.people
        , particlesView overlay.particles
        , weatherView overlay.clock s
        , lightView overlay.day
        , nightView overlay.night
        , hud s
        , pickerView sprites picker s
        , bottomBar overlay s
        ]



-- JOBS, PARTICLES, NIGHT


{-| A little icon at each slot's top-right for the job it needs next, so she can plan
her daylight. Sowing is left out (every empty slot would show it); a queued slot
shows three dots instead.
-}
jobIcons : Sprites -> Overlay -> GameState -> List Renderable
jobIcons sprites overlay s =
    List.range 0 (List.length s.slots - 1)
        |> List.concatMap
            (\i ->
                let
                    r =
                        Layout.slotRect i

                    x =
                        toFloat (r.x + r.w - 9)

                    y =
                        toFloat r.y + 1
                in
                if List.member i overlay.queued then
                    [ shapes [ fill (Color.rgba 0 0 0 0.45) ] [ rect ( x, y ) 8 5 ]
                    , shapes [ fill (Color.rgb255 0xFF 0xF6 0xE0) ] [ rect ( x + 1, y + 2 ) 1 1, rect ( x + 3.5, y + 2 ) 1 1, rect ( x + 6, y + 2 ) 1 1 ]
                    ]

                else
                    case Step.nextJob s i of
                        Just SowJob ->
                            []

                        -- the slug and weed sprites are their own sign
                        Just SlugJob ->
                            if sprites.pests == Nothing then
                                icon x y SlugJob

                            else
                                []

                        Just WeedJob ->
                            if sprites.pests == Nothing then
                                icon x y WeedJob

                            else
                                []

                        Just HarvestJob ->
                            if Step.pickAt s i == "pick" then
                                icon x y HarvestJob

                            else
                                scissors x y

                        Just job ->
                            icon x y job

                        Nothing ->
                            []
            )


{-| The job icon for flowers to cut or deadhead: steel blades, red handles. -}
scissors : Float -> Float -> List Renderable
scissors x y =
    let
        px colour cells =
            shapes [ fill colour ] (List.map (\( a, b ) -> rect ( x + a, y + b ) 1 1) cells)
    in
    [ shapes [ fill (Color.rgba 0.1 0.08 0.06 0.55) ] [ rect ( x - 1, y - 1 ) 9 9 ]
    , px (Color.rgb255 0xD8 0xDC 0xE0) [ ( 1, 0 ), ( 5, 0 ), ( 2, 1 ), ( 4, 1 ), ( 2, 3 ), ( 4, 3 ) ]
    , px (Color.rgb255 0x70 0x74 0x78) [ ( 3, 2 ) ]
    , px (Color.rgb255 0xE0 0x40 0x30) [ ( 1, 4 ), ( 5, 4 ), ( 0, 5 ), ( 2, 5 ), ( 4, 5 ), ( 6, 5 ), ( 1, 6 ), ( 5, 6 ) ]
    ]


icon : Float -> Float -> Job -> List Renderable
icon x y job =
    let
        px colour cells =
            shapes [ fill colour ] (List.map (\( a, b ) -> rect ( x + a, y + b ) 1 1) cells)

        plate =
            shapes [ fill (Color.rgba 0.1 0.08 0.06 0.55) ] [ rect ( x - 1, y - 1 ) 9 9 ]
    in
    plate
        :: (case job of
                WaterJob ->
                    [ px (Color.rgb255 0x8F 0xC8 0xF0) [ ( 3, 0 ), ( 3, 1 ), ( 2, 2 ), ( 3, 2 ), ( 4, 2 ), ( 1, 3 ), ( 2, 3 ), ( 3, 3 ), ( 4, 3 ), ( 5, 3 ), ( 1, 4 ), ( 2, 4 ), ( 3, 4 ), ( 4, 4 ), ( 5, 4 ), ( 2, 5 ), ( 3, 5 ), ( 4, 5 ) ]
                    , px (Color.rgb255 0xE8 0xF6 0xFF) [ ( 2, 3 ) ]
                    ]

                HarvestJob ->
                    [ px (Color.rgb255 0xF2 0xC9 0x4C) [ ( 3, 0 ), ( 3, 1 ), ( 0, 2 ), ( 1, 2 ), ( 2, 2 ), ( 3, 2 ), ( 4, 2 ), ( 5, 2 ), ( 6, 2 ), ( 1, 3 ), ( 2, 3 ), ( 3, 3 ), ( 4, 3 ), ( 5, 3 ), ( 2, 4 ), ( 3, 4 ), ( 4, 4 ), ( 1, 5 ), ( 2, 5 ), ( 4, 5 ), ( 5, 5 ), ( 1, 6 ), ( 5, 6 ) ] ]

                ClearJob ->
                    [ px (Color.rgb255 0xC8 0xBC 0xA8) [ ( 1, 1 ), ( 5, 1 ), ( 2, 2 ), ( 4, 2 ), ( 3, 3 ), ( 2, 4 ), ( 4, 4 ), ( 1, 5 ), ( 5, 5 ) ] ]

                SlugJob ->
                    [ px (Color.rgb255 0xA8 0x84 0x58) [ ( 1, 4 ), ( 2, 4 ), ( 3, 4 ), ( 4, 4 ), ( 5, 4 ), ( 2, 3 ), ( 3, 3 ), ( 4, 3 ), ( 5, 3 ), ( 5, 2 ), ( 6, 1 ), ( 4, 1 ) ]
                    , px (Color.rgb255 0x30 0x24 0x18) [ ( 6, 0 ), ( 4, 0 ) ]
                    ]

                WeedJob ->
                    [ px (Color.rgb255 0x7C 0xC0 0x50) [ ( 3, 1 ), ( 3, 2 ), ( 3, 3 ), ( 3, 4 ), ( 3, 5 ), ( 1, 2 ), ( 2, 3 ), ( 5, 1 ), ( 4, 2 ), ( 1, 5 ), ( 2, 5 ), ( 4, 5 ), ( 5, 5 ) ] ]

                TendJob _ ->
                    [ px (Color.rgb255 0xF0 0x9A 0x4A) [ ( 1, 1 ), ( 2, 2 ), ( 3, 3 ), ( 4, 2 ), ( 5, 1 ), ( 1, 2 ), ( 5, 2 ), ( 3, 4 ), ( 2, 5 ), ( 4, 5 ) ] ]

                CoverJob ->
                    [ px (Color.rgb255 0xF4 0xF4 0xEC) [ ( 1, 1 ), ( 2, 1 ), ( 3, 1 ), ( 4, 1 ), ( 5, 1 ), ( 1, 2 ), ( 2, 2 ), ( 3, 2 ), ( 4, 2 ), ( 5, 2 ), ( 1, 3 ), ( 2, 3 ), ( 3, 3 ), ( 4, 3 ), ( 5, 3 ), ( 1, 4 ), ( 3, 4 ), ( 5, 4 ) ]
                    , px (Color.rgb255 0xA8 0xC8 0xE8) [ ( 3, 6 ), ( 1, 6 ), ( 5, 6 ) ]
                    ]

                UncoverJob ->
                    [ px (Color.rgb255 0xF4 0xF4 0xEC) [ ( 1, 3 ), ( 2, 2 ), ( 3, 1 ), ( 4, 2 ), ( 5, 3 ), ( 2, 3 ), ( 3, 2 ), ( 4, 3 ) ]
                    , px (Color.rgb255 0xF2 0xC9 0x4C) [ ( 3, 5 ), ( 2, 5 ), ( 4, 5 ) ]
                    ]

                SowJob ->
                    []
           )


particlesView : List Particle -> List Renderable
particlesView ps =
    ps
        |> List.filter (\p -> p.delay <= 0)
        |> List.map (\p -> shapes [ fill p.colour ] [ rect ( toFloat (round p.x), toFloat (round p.y) ) p.size p.size ])


{-| The night between weeks: the garden darkens to blue, and stars come out. -}
nightView : Float -> List Renderable
nightView dark =
    if dark <= 0 then
        []

    else
        shapes [ fill (Color.rgba 0.06 0.08 0.2 (0.7 * dark)) ] [ rect ( 0, 0 ) 180 320 ]
            :: (if dark > 0.4 then
                    [ shapes [ fill (Color.rgba 1 1 0.9 ((dark - 0.4) / 0.6)) ]
                        (List.map (\( a, b ) -> rect ( a, b ) 1 1)
                            [ ( 14, 40 ), ( 40, 52 ), ( 71, 38 ), ( 120, 44 ), ( 150, 60 ), ( 168, 36 ), ( 100, 70 ), ( 30, 90 ), ( 160, 100 ), ( 60, 120 ), ( 132, 140 ), ( 20, 160 ) ]
                        )
                    ]

                else
                    []
               )


{-| The bottom band: the basket of harvests, the daylight left as suns, and Next week. -}
bottomBar : Overlay -> GameState -> List Renderable
bottomBar overlay s =
    let
        total =
            (Step.currentSeason s).daylight

        left =
            max 0 (s.daylight - overlay.reserved)

        b =
            Layout.nextWeekButton

        bounce =
            if overlay.basketBounce then
                -1

            else
                0

        picked =
            Dict.foldl (\_ n acc -> acc + n) 0 s.harvests

        sun k =
            let
                sx =
                    toFloat (34 + k * 10)

                lit =
                    k < left
            in
            shapes
                [ fill
                    (if lit && left == 1 then
                        Color.rgb255 0xF0 0x7C 0x3C

                     else if lit && 2 * left <= total then
                        Color.rgb255 0xF6 0xA8 0x40

                     else if lit then
                        Color.rgb255 0xF6 0xCC 0x48

                     else
                        Color.rgba 1 1 1 0.18
                    )
                ]
                [ rect ( sx + 1, 294 ) 5 7, rect ( sx, 295 ) 7 5, rect ( sx + 3, 292 ) 1 1, rect ( sx + 3, 302 ) 1 1, rect ( sx - 2, 297 ) 1 1, rect ( sx + 8, 297 ) 1 1 ]

        ready =
            left == 0
    in
    [ shapes [ fill (Color.rgb255 0x4A 0x3A 0x2C) ] [ rect ( 0, 274 ) 180 46 ]
    , shapes [ fill (Color.rgb255 0x6A 0x52 0x3C) ] [ rect ( 0, 274 ) 180 1 ]

    -- the basket
    , shapes [ fill (Color.rgb255 0xB0 0x84 0x50) ] [ rect ( 6, 292 + bounce ) 18 9 ]
    , shapes [ fill (Color.rgb255 0x8A 0x62 0x38) ] [ rect ( 6, 295 + bounce ) 18 1, rect ( 6, 298 + bounce ) 18 1 ]
    , shapes [ fill (Color.rgb255 0xD0 0xA8 0x70) ] [ rect ( 8, 288 + bounce ) 1 4, rect ( 21, 288 + bounce ) 1 4, rect ( 9, 287 + bounce ) 12 1 ]
    , Font.draw (Color.rgb255 0xF4 0xEC 0xD8) Font.Center ( 15, 312 ) (String.fromInt picked)
    , Font.draw (Color.rgb255 0xF4 0xEC 0xD8) Font.Left ( 33, 286 ) "Daylight"
    ]
        ++ List.map sun (List.range 0 (total - 1))
        ++ [ shapes
                [ fill
                    (if ready then
                        Color.rgb255 0xF6 0xCC 0x48

                     else
                        Color.rgb255 0xE8 0xDC 0xC0
                    )
                ]
                [ rect ( toFloat b.x, toFloat b.y ) (toFloat b.w) (toFloat b.h) ]
           , shapes [ fill (Color.rgb255 0x2C 0x22 0x18) ] [ rect ( toFloat b.x, toFloat (b.y + b.h - 2) ) (toFloat b.w) 2 ]
           , Font.draw (Color.rgb255 0x2C 0x22 0x18) Font.Center ( toFloat b.x + toFloat b.w / 2, toFloat b.y + 16 ) "Next week"
           ]



-- GROUNDS


background : Sprites -> GameState -> List Renderable
background sprites s =
    let
        seasonRow =
            List.indexedMap Tuple.pair s.content.seasons
                |> List.filter (\( _, season ) -> season.id == (Step.currentSeason s).id)
                |> List.head
                |> Maybe.map Tuple.first
                |> Maybe.withDefault 0

        pal =
            palette s

        rectOf r colour =
            shapes [ fill colour ] [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) (toFloat r.h) ]
    in
    case Sprites.garden seasonRow sprites of
        Just backdrop ->
            [ shapes [ fill pal.sky ] [ rect ( 0, 0 ) 180 320 ]
            , texture [] ( 0, 34 ) backdrop
            ]

        Nothing ->
            flatBackground s


flatBackground : GameState -> List Renderable
flatBackground s =
    let
        pal =
            palette s

        rectOf r colour =
            shapes [ fill colour ] [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) (toFloat r.h) ]
    in
    [ shapes [ fill pal.sky ] [ rect ( 0, 0 ) 180 320 ]
    , shapes [ fill pal.ground ] [ rect ( 0, 34 ) 180 192 ]
    , -- gravel path between the beds and the greenhouse
      shapes [ fill pal.path ] [ rect ( 85, 34 ) 9 192 ]
    , rectOf Layout.patio pal.path
    , rectOf Layout.windowsillWall (Color.rgb255 0xB0 0x9A 0x84)
    , rectOf Layout.greenhouseFrame (Color.rgb255 0xF4 0xF4 0xEE)
    , shapes [ fill (Color.rgb255 0xD4 0xE8 0xE8) ] [ rect ( 101, 45 ) 70 70 ]
    ]



-- WEATHER OVERLAYS

{-| The week's weather, drawn over the garden and moving: rain streaks and splashes,
gusts and tumbling leaves in a gale, drifting snow, glints of frost, and mist.
Each drop or flake is placed by a fixed scatter and moved by the clock, so nothing
needs storing between frames.
-}
weatherView : Float -> GameState -> List Renderable
weatherView clock s =
    let
        top =
            34

        height =
            238

        -- a fixed scatter in [0, 1) for drop k
        scatter k salt =
            let
                v =
                    sin (toFloat k * 12.9898 + salt * 78.233) * 43758.5453
            in
            v - toFloat (floor v)

        wrap v m =
            v - m * toFloat (floor (v / m))

        rain n speed len alpha =
            shapes [ fill (Color.rgba 0.75 0.85 0.95 alpha) ]
                (List.range 0 (n - 1)
                    |> List.concatMap
                        (\k ->
                            let
                                v =
                                    speed * (0.8 + 0.4 * scatter k 3)

                                yy =
                                    wrap (scatter k 1 * toFloat height + clock * v) (toFloat height)

                                xx =
                                    wrap (scatter k 2 * 190 - yy * 0.25) 190 - 5
                            in
                            [ rect ( toFloat (round xx), toFloat (round yy + top) ) 1 len ]
                        )
                )

        splashes n =
            shapes [ fill (Color.rgba 0.85 0.92 1 0.7) ]
                (List.range 0 (n - 1)
                    |> List.concatMap
                        (\k ->
                            let
                                life =
                                    wrap (clock + scatter k 5 * 600) 600

                                xx =
                                    toFloat (round (scatter (k + floor ((clock + scatter k 5 * 600) / 600) * 31) 6 * 176))

                                yy =
                                    toFloat (round (scatter (k + floor ((clock + scatter k 5 * 600) / 600) * 31) 7 * 230 + toFloat top))
                            in
                            if life < 160 then
                                [ rect ( xx - 1, yy ) 1 1, rect ( xx + 1, yy ) 1 1, rect ( xx, yy - 1 ) 1 1 ]

                            else if life < 260 then
                                [ rect ( xx - 2, yy + 1 ) 1 1, rect ( xx + 2, yy + 1 ) 1 1 ]

                            else
                                []
                        )
                )

        gusts =
            shapes [ fill (Color.rgba 1 1 1 0.5) ]
                (List.range 0 23
                    |> List.map
                        (\k ->
                            let
                                v =
                                    0.22 * (0.7 + 0.6 * scatter k 8)

                                xx =
                                    wrap (scatter k 9 * 260 + clock * v) 260 - 40

                                yy =
                                    toFloat (round (scatter k 10 * toFloat height + toFloat top + 3 * sin (clock / 300 + toFloat k)))
                            in
                            rect ( toFloat (round xx), yy ) (toFloat (8 + round (scatter k 11 * 14))) 1
                        )
                )

        leaves =
            List.range 0 17
                |> List.map
                    (\k ->
                        let
                            v =
                                0.12 * (0.7 + 0.6 * scatter k 12)

                            xx =
                                wrap (scatter k 13 * 220 + clock * v) 220 - 20

                            yy =
                                wrap (scatter k 14 * toFloat height + 8 * sin (clock / 260 + toFloat k * 2) + clock * 0.02) (toFloat height) + toFloat top

                            colour =
                                if modBy 3 k == 0 then
                                    Color.rgb255 0xC0 0x70 0x2A

                                else if modBy 3 k == 1 then
                                    Color.rgb255 0x8A 0xB0 0x40

                                else
                                    Color.rgb255 0xE0 0x9A 0x3A

                            flip =
                                sin (clock / 90 + toFloat k) > 0
                        in
                        shapes [ fill colour ]
                            (if flip then
                                [ rect ( toFloat (round xx), toFloat (round yy) ) 3 2, rect ( toFloat (round xx) + 1, toFloat (round yy) + 2 ) 1 1 ]

                             else
                                [ rect ( toFloat (round xx), toFloat (round yy) ) 2 3 ]
                            )
                    )

        snow =
            shapes [ fill (Color.rgba 1 1 1 0.9) ]
                (List.range 0 69
                    |> List.map
                        (\k ->
                            let
                                v =
                                    0.018 * (0.6 + 0.8 * scatter k 15)

                                yy =
                                    wrap (scatter k 16 * toFloat height + clock * v) (toFloat height) + toFloat top

                                xx =
                                    wrap (scatter k 17 * 180 + 4 * sin (clock / 700 + toFloat k)) 180

                                size =
                                    if scatter k 18 > 0.7 then
                                        2

                                    else
                                        1
                            in
                            rect ( toFloat (round xx), toFloat (round yy) ) size size
                        )
                )

        -- snow lying along the tops of the bed frames, the greenhouse, the water butt,
        -- the compost bay, the bench and the walls
        lying =
            shapes [ fill (Color.rgb255 0xF4 0xF8 0xFC) ]
                (List.map (\j -> rect ( 6, toFloat (37 + 30 * j) ) 81 2) (List.range 0 4)
                    ++ [ rect ( 98, 41 ) 76 2
                       , rect ( 98, 77 ) 76 2
                       , rect ( 153, 130 ) 20 3
                       , rect ( 98, 133 ) 26 2
                       , rect ( 112, 167 ) 30 2
                       , rect ( 0, 34 ) 5 2
                       , rect ( 94, 185 ) 86 2
                       , rect ( 95, 221 ) 85 2
                       ]
                )

        glints =
            shapes [ fill (Color.rgba 1 1 1 0.95) ]
                (List.range 0 11
                    |> List.concatMap
                        (\k ->
                            let
                                life =
                                    wrap (clock + scatter k 19 * 1400) 1400

                                n =
                                    k + floor ((clock + scatter k 19 * 1400) / 1400) * 17

                                xx =
                                    toFloat (round (scatter n 20 * 176 + 2))

                                yy =
                                    toFloat (round (scatter n 21 * 186 + toFloat top + 2))
                            in
                            if life < 220 then
                                [ rect ( xx, yy ) 1 1, rect ( xx - 1, yy ) 1 1, rect ( xx + 1, yy ) 1 1, rect ( xx, yy - 1 ) 1 1, rect ( xx, yy + 1 ) 1 1 ]

                            else if life < 420 then
                                [ rect ( xx, yy ) 1 1 ]

                            else
                                []
                        )
                )

        tint r g b a =
            [ shapes [ fill (Color.rgba r g b a) ] [ rect ( 0, toFloat top ) 180 (toFloat height) ] ]

        moving =
            case s.weather of
                Drizzle ->
                    tint 0.3 0.35 0.45 0.1 ++ [ rain 36 0.11 3 0.45 ]

                HeavyRain ->
                    tint 0.15 0.2 0.32 0.22 ++ [ rain 90 0.24 5 0.6, splashes 18 ]

                Gale ->
                    tint 0.3 0.32 0.36 0.08 ++ (gusts :: leaves)

                Snow ->
                    tint 1 1 1 0.22 ++ [ lying, snow ]

                Frost ->
                    tint 1 1 1 0.22 ++ [ glints ]

                Sunny ->
                    []

        mist =
            if s.mist then
                tint 0.7 0.72 0.7 0.3

            else
                []
    in
    moving ++ mist



-- CRITTERS


{-| The robin is always about: it perches somewhere new each week, stands, pecks
and hops. Sean's cat sits on the wall the week it visits, or naps in a bed.
-}
critters : Sprites -> Float -> GameState -> List Renderable
critters sprites clock s =
    let
        perches =
            [ ( 46, 68 ), ( 163, 132 ), ( 110, 135 ), ( 121, 169 ), ( 139, 146 ), ( 20, 128 ), ( 110, 223 ), ( 89, 150 ) ]

        ( px, py ) =
            perches
                |> List.drop (modBy (List.length perches) (s.week * 5 + 3))
                |> List.head
                |> Maybe.withDefault ( 30, 63 )

        facingLeft =
            modBy 2 s.week == 1

        phase =
            clock - 4200 * toFloat (floor (clock / 4200))

        ( frame, dy, dx ) =
            if phase < 1800 then
                ( 0, 0, 0 )

            else if phase < 2100 then
                ( 1, 0, 0 )

            else if phase < 2400 then
                ( 0, 0, 0 )

            else if phase < 2700 then
                ( 1, 0, 0 )

            else if phase < 3300 then
                ( 0, 0, 0 )

            else if phase < 3500 then
                ( 2, -2, 1 )

            else
                ( 0, 0, 2 )

        hop =
            if facingLeft then
                -dx

            else
                dx

        robin =
            Sprites.critter
                (frame
                    + (if facingLeft then
                        3

                       else
                        0
                      )
                )
                sprites
                |> Maybe.map (\t -> [ texture [] ( px - 8 + hop, py - 13 + dy ) t ])
                |> Maybe.withDefault []

        catVisits =
            List.member "cat" s.lastCameo

        flick =
            phase > 3000 && phase < 3400

        cat =
            if catVisits then
                Sprites.critter
                    (if flick then
                        7

                     else
                        6
                    )
                    sprites
                    |> Maybe.map (\t -> [ texture [] ( -3, 140 ) t ])
                    |> Maybe.withDefault []

            else
                []
    in
    robin ++ cat ++ bumblebee clock s ++ cressHead clock s ++ birthday clock s



{-| Gerald, T's cress-head egg, in an egg cup in front of the first windowsill pot.
Sown with a felt-pen face in week 9; his cress hair comes up in week 10 (the week
T names him, when he twinkles so she can find him), grows bushier, and he is gone
after week 15. Drawn from pixel maps with a dark outline so he reads at a glance.
-}
cressHead : Float -> GameState -> List Renderable
cressHead clock s =
    if s.week < 9 || s.week > 15 then
        []

    else
        let
            -- the left edge of the egg and the sill he stands on
            left =
                107

            base =
                221

            egg =
                [ "...####..."
                , "..######.."
                , ".########."
                , ".########."
                , "##########"
                , "##########"
                , "##########"
                , "##########"
                , ".########."
                , ".########."
                ]

            cup =
                [ "########"
                , "########"
                , ".######."
                , "..####.."
                , "...##..."
                , ".######."
                ]

            cells rows x0 y0 =
                List.indexedMap
                    (\j row ->
                        String.toList row
                            |> List.indexedMap Tuple.pair
                            |> List.filter (\( _, ch ) -> ch == '#')
                            |> List.map (\( i, _ ) -> ( x0 + i, y0 + j ))
                    )
                    rows
                    |> List.concat

            eggCells =
                cells egg 0 -15

            cupCells =
                cells cup 1 -5

            hair =
                clamp 0 3 (s.week - 9)

            sway =
                if modBy 2 (floor (clock / 900)) == 0 then
                    0

                else
                    1

            -- each sprig: how tall it grows when the hair is full
            sprigs =
                [ ( 2, 3 ), ( 3, 5 ), ( 4, 4 ), ( 5, 5 ), ( 6, 3 ), ( 7, 4 ) ]
                    |> List.map (\( x, h ) -> ( x, (h * hair + 2) // 3 ))
                    |> List.filter (\( _, h ) -> h > 0)

            stems =
                List.concatMap (\( x, h ) -> List.map (\k -> ( x, -16 - k )) (List.range 0 (h - 2))) sprigs

            leaves =
                List.concatMap (\( x, h ) -> [ ( x + sway, -15 - h ), ( x - 1 + sway, -15 - h ) ]) sprigs

            px colour list =
                shapes [ fill colour ] (List.map (\( x, y ) -> rect ( toFloat (left + x), toFloat (base + y) ) 1 1) list)

            outline list =
                List.concatMap (\( x, y ) -> [ ( x - 1, y ), ( x + 1, y ), ( x, y - 1 ), ( x, y + 1 ) ]) list

            twinkle =
                if s.week == 10 then
                    let
                        phase =
                            modBy 4 (floor (clock / 300))

                        spots =
                            [ ( -3, -18 ), ( 12, -14 ), ( -2, -7 ), ( 11, -21 ) ]
                    in
                    List.drop phase spots
                        |> List.take 1
                        |> List.concatMap (\( x, y ) -> [ ( x, y ), ( x - 1, y ), ( x + 1, y ), ( x, y - 1 ), ( x, y + 1 ) ])
                        |> px (Color.rgb255 0xFF 0xF6 0xC0)
                        |> List.singleton

                else
                    []
        in
        [ px (Color.rgb255 0x2A 0x22 0x1C) (outline (eggCells ++ cupCells ++ stems ++ leaves))
        , px (Color.rgb255 0xF6 0xF0 0xE4) eggCells
        , px (Color.rgb255 0xD6 0xCC 0xBA) [ ( 9, -11 ), ( 9, -10 ), ( 9, -9 ), ( 9, -8 ), ( 8, -7 ), ( 8, -6 ) ]
        , px (Color.rgb255 0x46 0x76 0xC4) cupCells
        , px (Color.rgb255 0x7C 0xAA 0xE8) [ ( 1, -5 ), ( 1, -4 ), ( 2, -3 ) ]

        -- the felt-pen face: eyes, a big smile, pink cheeks
        , px (Color.rgb255 0x1C 0x16 0x12) [ ( 3, -12 ), ( 3, -11 ), ( 6, -12 ), ( 6, -11 ), ( 2, -9 ), ( 3, -8 ), ( 4, -8 ), ( 5, -8 ), ( 6, -8 ), ( 7, -9 ) ]
        , px (Color.rgb255 0xF0 0x88 0x88) [ ( 1, -10 ), ( 8, -10 ) ]
        , px (Color.rgb255 0x5A 0x9A 0x34) stems
        , px (Color.rgb255 0x9C 0xDC 0x5A) leaves
        ]
            ++ twinkle


{-| Her birthday, when the year ends: bunting across the garden and a greeting.
-}
birthday : Float -> GameState -> List Renderable
birthday clock s =
    if not s.finished then
        []

    else
        let
            colours =
                [ Color.rgb255 0xE8 0x4A 0x5A, Color.rgb255 0xF6 0xC8 0x30, Color.rgb255 0x5A 0xB8 0xE8, Color.rgb255 0x7C 0xC8 0x50, Color.rgb255 0xF0 0x8A 0xC0 ]

            -- the string sags between the two walls; each flag hangs from it and flutters
            sag x =
                38 + 6 * sin (pi * x / 180)

            flag k =
                let
                    x =
                        toFloat (4 + k * 10)

                    top =
                        toFloat (round (sag (x + 3)))

                    flutter =
                        if modBy 2 (floor (clock / 400) + k) == 0 then
                            0

                        else
                            1

                    colour =
                        List.drop (modBy 5 k) colours |> List.head |> Maybe.withDefault Color.white
                in
                shapes [ fill colour ]
                    [ rect ( x, top ) 7 2, rect ( x + 1, top + 2 ) 5 2, rect ( x + 2 + flutter, top + 4 ) 2 2 ]

            string =
                shapes [ fill (Color.rgb255 0xF4 0xEC 0xD8) ]
                    (List.range 0 179 |> List.map (\x -> rect ( toFloat x, toFloat (round (sag (toFloat x))) - 1 ) 1 1))

            bob =
                toFloat (round (1.5 * sin (clock / 350)))
        in
        string
            :: List.map flag (List.range 0 17)
            ++ Font.shadowed (Color.rgb255 0xFF 0xF6 0xE0) Font.Center ( 90, 62 + bob ) "Happy birthday!"


{-| The first bumblebee (story week 17) on a clump of crocuses on the lawn, which
flower weeks 16 to 20. On sunny weeks after that, until mid-September, a bee
works whatever flowers are out, or the lawn if none are.
-}
bumblebee : Float -> GameState -> List Renderable
bumblebee clock s =
    let
        crocusWeeks =
            s.week >= 16 && s.week <= 20

        flowering i slot =
            case slot of
                Occupied ps ->
                    case Content.plantById ps.plant s.content of
                        Just plant ->
                            if plant.pick /= "pick" && (Plants.stage plant ps.points == Mature || Plants.stage plant ps.points == Ready) then
                                let
                                    r =
                                        Layout.slotRect i
                                in
                                Just ( toFloat r.x + toFloat r.w / 2, toFloat r.y + toFloat r.h / 2 )

                            else
                                Nothing

                        Nothing ->
                            Nothing

                _ ->
                    Nothing

        flowers =
            List.indexedMap flowering s.slots |> List.filterMap identity

        -- it moves to another flower every few seconds
        visit =
            floor (clock / 5200)

        home =
            if crocusWeeks then
                Just ( 32, 213 )

            else if s.week > 17 && s.week <= 46 && s.weather == Sunny then
                List.drop (modBy (max 1 (List.length flowers)) visit) flowers
                    |> List.head
                    |> Maybe.withDefault ( 45, 205 )
                    |> Just

            else
                Nothing

        -- each crocus: a goblet of petals with a paler tip, a gold heart, a stem and leaves
        crocus ( cx, petal ) =
            let
                p colour cells =
                    shapes [ fill colour ] (List.map (\( a, b ) -> rect ( cx + a, 213 + b ) 1 1) cells)
            in
            [ p (Color.rgb255 0x4E 0x8E 0x3A) [ ( 1, 4 ), ( 1, 5 ), ( 1, 6 ), ( 0, 5 ), ( 0, 6 ), ( 2, 6 ), ( 3, 5 ) ]
            , p petal [ ( 0, 1 ), ( 2, 1 ), ( 0, 2 ), ( 1, 2 ), ( 2, 2 ), ( 1, 3 ) ]
            , p (Color.rgb255 0xF8 0xF2 0xFF) [ ( 0, 0 ), ( 2, 0 ) ]
            , p (Color.rgb255 0xF2 0xB8 0x30) [ ( 1, 1 ) ]
            ]

        purple =
            Color.rgb255 0x9A 0x5C 0xD8

        crocuses =
            if crocusWeeks then
                List.concatMap crocus
                    [ ( 18, purple ), ( 23, Color.rgb255 0xE8 0xE0 0xF4 ), ( 28, purple ), ( 33, Color.rgb255 0xF0 0xB8 0x28 ), ( 38, purple ), ( 43, Color.rgb255 0xE8 0xE0 0xF4 ), ( 48, purple ) ]

            else
                []

        bee ( cx, cy ) =
            let
                t =
                    clock

                bx =
                    toFloat (round (cx + 13 * sin (t / 900) + 3 * sin (t / 210)))

                by =
                    toFloat (round (cy - 8 + 4 * sin (t / 560) + 1.5 * sin (t / 130)))

                right =
                    cos (t / 900) >= 0

                -- body columns from tail (0) to head (5)
                col k =
                    if right then
                        bx + toFloat k

                    else
                        bx + toFloat (5 - k)

                px colour cells =
                    shapes [ fill colour ] (List.map (\( k, row ) -> rect ( col k, by + toFloat row ) 1 1) cells)

                wingsUp =
                    modBy 2 (floor (t / 50)) == 0
            in
            [ shapes [ fill (Color.rgba 0 0 0 0.22) ] [ rect ( bx + 1, by + 9 ) 5 1 ]
            , px (Color.rgb255 0xF4 0xEC 0xDC) [ ( 0, 2 ) ]
            , px (Color.rgb255 0x1C 0x16 0x12) [ ( 1, 1 ), ( 1, 2 ), ( 1, 3 ), ( 4, 1 ), ( 4, 2 ), ( 4, 3 ), ( 5, 2 ), ( 5, 3 ) ]
            , px (Color.rgb255 0xF6 0xC8 0x30) [ ( 2, 1 ), ( 3, 1 ), ( 2, 2 ), ( 3, 2 ), ( 2, 3 ), ( 3, 3 ) ]
            , px (Color.rgb255 0xFF 0xF0 0x90) [ ( 2, 1 ) ]
            , if wingsUp then
                px (Color.rgba 0.9 0.95 1 0.9) [ ( 2, -1 ), ( 3, -1 ), ( 1, -1 ), ( 2, 0 ), ( 3, 0 ) ]

              else
                px (Color.rgba 0.9 0.95 1 0.55) [ ( 2, 0 ), ( 3, 0 ), ( 4, 0 ) ]
            ]
    in
    crocuses ++ (home |> Maybe.map bee |> Maybe.withDefault [])



-- SLOTS


slotView : Sprites -> Float -> GameState -> Int -> Slot -> List Renderable
slotView sprites clock s i slot =
    let
        r =
            Layout.slotRect i

        x =
            toFloat r.x

        y =
            toFloat r.y

        pal =
            palette s

        moisture =
            Step.moistureAt (Garden.placeOf i) s

        outdoors =
            case Garden.placeOf i of
                Bed _ ->
                    True

                _ ->
                    False

        soilColumn =
            if outdoors && (s.weather == Frost || s.weather == Snow) then
                3

            else if moisture >= 4 then
                2

            else if moisture == 0 then
                0

            else
                1

        -- greenhouse slots are larger than a tile: the tile sits in the middle
        inset =
            toFloat ((r.w - 24) // 2)

        soilTile =
            case Sprites.soil soilColumn sprites of
                Just t ->
                    [ shapes [ fill pal.soil ] [ rect ( x, y ) (toFloat r.w) (toFloat r.h) ]
                    , texture [] ( x + inset, y + inset ) t
                    ]

                Nothing ->
                    [ shapes [ fill pal.soil ] [ rect ( x, y ) 24 24 ] ]

        -- a 24 x 40 plant cell: its soil line (row 37) sits on tile row 22, so tall
        -- crops reach up over the bed behind
        plantAt row column =
            Sprites.plant row column sprites
                |> Maybe.map (\t -> texture [] ( x + inset + sway, y + inset + 22 - 37 ) t)

        -- in a gale every plant outdoors leans with the gusts, a pixel or two
        sway =
            if outdoors && s.weather == Gale then
                toFloat (round (0.6 + 0.9 * sin (clock / 170 + toFloat i * 1.7)))

            else
                0

        -- weeds come up at the front corner; slugs sit on the leaves
        pests ps =
            (if ps.weeds then
                Sprites.pest 1 sprites |> Maybe.map (\t -> [ texture [] ( x + inset - 2, y + inset + 9 ) t ]) |> Maybe.withDefault []

             else
                []
            )
                ++ (if ps.slugs then
                        Sprites.pest 0 sprites |> Maybe.map (\t -> [ texture [] ( x + inset + 9, y + inset + 4 ) t ]) |> Maybe.withDefault []

                    else
                        []
                   )

        rowOf id =
            List.indexedMap Tuple.pair s.content.plants
                |> List.filter (\( _, p ) -> p.id == id)
                |> List.head
                |> Maybe.map Tuple.first

        -- wet and dry must read without colour: waterlogged shows puddles, dry shows cracks
        covered =
            case Garden.placeOf i of
                Bed j ->
                    (Step.placeAt (Garden.placeFromIndex j) s).covered

                _ ->
                    False

        fleece =
            if covered then
                [ shapes [ fill (Color.rgba 0.95 0.95 0.9 0.55) ] [ rect ( x, y ) 24 24 ] ]

            else
                []

        moistureMarks =
            if moisture >= 4 then
                [ shapes [ fill (Color.rgba 0.4 0.6 0.8 0.5) ] [ rect ( x + 3, y + 4 ) 6 3 ]
                , shapes [ fill (Color.rgba 0.4 0.6 0.8 0.5) ] [ rect ( x + 14, y + 15 ) 5 3 ]
                ]

            else if moisture == 0 then
                [ shapes [ fill (Color.rgba 0.8 0.7 0.6 0.8) ] [ rect ( x + 4, y + 18 ) 4 1 ]
                , shapes [ fill (Color.rgba 0.8 0.7 0.6 0.8) ] [ rect ( x + 15, y + 6 ) 4 1 ]
                ]

            else
                []
    in
    (case sprites.soil of
        Just _ ->
            -- the soil tiles draw dry cracks and puddles themselves
            soilTile

        Nothing ->
            soilTile ++ moistureMarks
    )
        ++ fleece
        ++ (case slot of
                Empty ->
                    []

                -- weeds come up in the middle of a bare spot
                Weedy ->
                    Sprites.pest 1 sprites
                        |> Maybe.map (\t -> [ texture [] ( x + toFloat r.w / 2 - 8, y + toFloat r.h / 2 - 9 ) t ])
                        |> Maybe.withDefault [ shapes [ fill (Color.rgb255 0x5A 0x9A 0x3A) ] [ rect ( x + toFloat r.w / 2 - 3, y + toFloat r.h / 2 - 2 ) 6 4 ] ]

                Dead id ->
                    case rowOf id |> Maybe.andThen (\row -> plantAt row 6) of
                        Just husk ->
                            [ husk ]

                        Nothing ->
                            [ shapes [ fill (Color.rgb255 0x70 0x60 0x50) ] [ rect ( x + 8, y + 14 ) 8 4 ] ]

                Occupied ps ->
                    case Content.plantById ps.plant s.content of
                        Nothing ->
                            []

                        Just plant ->
                            let
                                stage =
                                    Plants.stage plant ps.points

                                column =
                                    if ps.drooped && stage /= Seed && stage /= Sprout then
                                        5

                                    else
                                        stageColumn stage
                            in
                            (case rowOf plant.id |> Maybe.andThen (\row -> plantAt row column) of
                                Just t ->
                                    [ t ]

                                Nothing ->
                                    plantShapes x y ps.drooped stage plant.colour pal.foliage
                            )
                                ++ (if ps.flattened then
                                        [ shapes [ fill pal.foliage ] [ rect ( x + 2, y + 16 ) 20 4 ] ]

                                    else
                                        []
                                   )
                                ++ (if ps.blighted then
                                        [ shapes [ fill (Color.rgb255 0x6A 0x3A 0x20) ] [ rect ( x + 5, y + 5 ) 4 3, rect ( x + 14, y + 10 ) 3 4 ] ]

                                    else
                                        []
                                   )
                                ++ pests ps
           )


stageColumn : Stage -> Int
stageColumn stage =
    case stage of
        Seed ->
            0

        Sprout ->
            1

        Growing ->
            2

        Mature ->
            3

        Ready ->
            4



-- FAMILY


{-| The family where `Ui.Actors` has put them, with a soft shadow at their feet and
a one-pixel bob on each step.
-}
family : Sprites -> List Figure -> List Renderable
family sprites people =
    let
        one f =
            case Sprites.person f.who f.frame sprites of
                Just t ->
                    let
                        w =
                            if f.who == "son" then
                                12

                            else
                                16

                        bob =
                            if f.frame == 1 || f.frame == 3 then
                                1

                            else
                                0
                    in
                    [ shapes [ fill (Color.rgba 0 0 0 0.2) ] [ rect ( f.x + 1, f.feet ) (w - 2) 1 ]
                    , texture [] ( f.x, f.feet - 24 - bob ) t
                    ]

                Nothing ->
                    []
    in
    List.concatMap one people


plantShapes : Float -> Float -> Bool -> Stage -> Color -> Color -> List Renderable
plantShapes x y drooped stage produce foliage =
    let
        green =
            if drooped then
                Color.rgb255 0x9A 0x9A 0x50

            else
                foliage
    in
    case stage of
        Seed ->
            [ shapes [ fill produce ] [ rect ( x + 9, y + 15 ) 6 4 ] ]

        Sprout ->
            [ shapes [ fill green ] [ rect ( x + 10, y + 11 ) 4 9 ] ]

        Growing ->
            [ shapes [ fill green ] [ rect ( x + 6, y + 6 ) 12 12 ] ]

        Mature ->
            [ shapes [ fill green ] [ rect ( x + 3, y + 3 ) 18 16 ] ]

        Ready ->
            [ shapes [ fill green ] [ rect ( x + 3, y + 3 ) 18 16 ]
            , shapes [ fill produce ] [ rect ( x + 6, y + 15 ) 12 6 ]
            ]



-- HUD AND PICKER


hud : GameState -> List Renderable
hud s =
    let
        season =
            Step.currentSeason s

        label =
            if s.week >= s.content.rules.lastWeek then
                "17 October"

            else
                "Week of " ++ Calendar.dateLabel s.week

        -- the bar runs from the floor to the ceiling, brown when low, amber, then green
        floorV =
            s.content.meter.floor

        ceilingV =
            s.content.meter.ceiling

        meterW =
            toFloat (s.meter - floorV) / toFloat (max 1 (ceilingV - floorV)) * 80

        third =
            (ceilingV - floorV) // 3

        meterColour =
            if s.meter < floorV + third then
                Color.rgb255 0xA8 0x6A 0x3E

            else if s.meter < floorV + 2 * third then
                Color.rgb255 0xE0 0xB0 0x40

            else
                Color.rgb255 0x7C 0xC0 0x50
    in
    [ shapes [ fill (Color.rgba 0 0 0 0.35) ] [ rect ( 0, 0 ) 180 30 ]
    , shapes [ fill (Color.rgb255 0x30 0x30 0x30) ] [ rect ( 8, 18 ) 80 6 ]
    , shapes [ fill meterColour ] [ rect ( 8, 18 ) meterW 6 ]
    ]
        ++ Font.shadowed (Color.rgb255 0xF4 0xEC 0xD8) Font.Left ( 6, 11 ) label
        ++ Font.shadowed (Color.rgb255 0xF4 0xEC 0xD8) Font.Right ( 174, 11 ) season.name
        ++ Font.shadowed (Color.rgb255 0xF4 0xEC 0xD8) Font.Left ( 91, 24 ) (String.fromInt s.meter)
        ++ Font.shadowed (Color.rgb255 0xF4 0xEC 0xD8) Font.Right ( 174, 24 ) ("next: " ++ Weather.label s.forecast)


{-| The seed picker: every crop in `plants.json`, with out-of-season crops greyed.
-}
pickerView : Sprites -> Maybe Int -> GameState -> List Renderable
pickerView sprites picker s =
    case picker of
        Nothing ->
            []

        Just _ ->
            let
                p =
                    Layout.pickerPanel

                season =
                    Step.currentSeason s

                row k plant =
                    let
                        r =
                            Layout.pickerRow k

                        inSeason =
                            List.member season.id plant.sowSeasons
                    in
                    -- the crop's ready picture on a patch of soil; out of season, dimmed
                    [ shapes [ fill (Color.rgb255 0x3A 0x4A 0x34) ] [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) (toFloat r.h) ]
                    , shapes [ fill (Color.rgb255 0x58 0x3C 0x2C) ] [ rect ( toFloat r.x + 10, toFloat r.y + 20 ) 28 5 ]
                    ]
                        ++ (Sprites.plantIcon k sprites
                                |> Maybe.map (\t -> [ texture [] ( toFloat r.x + 12, toFloat r.y + 1 ) t ])
                                |> Maybe.withDefault []
                           )
                        ++ (if inSeason then
                                []

                            else
                                [ shapes [ fill (Color.rgba 0.23 0.29 0.2 0.65) ] [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) 26 ] ]
                           )
                        ++ [ Font.draw
                                (if inSeason then
                                    Color.white

                                 else
                                    Color.rgb255 0x90 0x90 0x90
                                )
                                Font.Center
                                ( toFloat r.x + toFloat r.w / 2, toFloat r.y + 32 )
                                plant.short
                           ]
            in
            [ shapes [ fill (Color.rgba 0.1 0.12 0.1 0.95) ] [ rect ( toFloat p.x, toFloat p.y ) (toFloat p.w) (toFloat p.h) ]
            , Font.draw Color.white Font.Left ( toFloat p.x + 6, toFloat p.y + 11 ) "Sow what?"
            ]
                ++ List.concat (List.indexedMap row s.content.plants)



-- TOOLBAR


toolbar : GameState -> List Renderable
toolbar s =
    Layout.toolButtons
        |> List.concatMap
            (\( tool, r ) ->
                let
                    selected =
                        tool == s.tool
                in
                [ shapes
                    [ fill
                        (if selected then
                            Color.rgb255 0xF0 0xD0 0x60

                         else
                            Color.rgb255 0x50 0x50 0x58
                        )
                    ]
                    [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) (toFloat r.h) ]
                , Font.draw
                    (if selected then
                        Color.black

                     else
                        Color.white
                    )
                    Font.Center
                    ( toFloat r.x + toFloat r.w / 2, toFloat r.y + 24 )
                    (toolName tool)
                ]
            )


toolName : Tool -> String
toolName tool =
    case tool of
        Seeds ->
            "Seeds"

        Can ->
            "Water"

        Hands ->
            "Hands"

        Fleece ->
            "Fleece"



-- THE LIGHT


{-| The light over the garden as the day goes: clear in the morning, golden in the
afternoon, low and rosy for the last hour, then dusk before the night.
-}
lightView : { gone : Float, dusk : Float } -> List Renderable
lightView day =
    let
        ramp a b x =
            clamp 0 1 ((x - a) / (b - a))

        golden =
            0.12 * ramp 0.3 1 day.gone

        rosy =
            0.09 * ramp 0.65 1 day.gone

        layer c =
            if Color.toRgba c |> .alpha |> (\a -> a <= 0.005) then
                []

            else
                [ shapes [ fill c ] [ rect ( 0, 30 ) 180 244 ] ]
    in
    List.concat
        [ layer (Color.rgba 1 0.72 0.3 golden)
        , layer (Color.rgba 0.95 0.42 0.32 rosy)
        , layer (Color.rgba 0.3 0.16 0.4 (0.4 * day.dusk))
        ]
