module Ui.Fx exposing
    ( Particle
    , forGrowth
    , forHarvestLanding
    , confetti
    , forJob
    , rain
    , tick
    )

{-| Small particles for the juice in docs/04-core-loop.md: water droplets, soil puffs,
a crop hopping into the basket, weeds and slugs flung away, sparkles. Presentation
only, and deterministic: spreads come from the particle's index, not a random seed.
-}

import Color exposing (Color)
import Sim.State exposing (Job(..))
import Ui.Layout as Layout


{-| Position and velocity in canvas pixels (per second); gravity pulls down. A
particle waits `delay` ms before it appears, then lives `ms`.
-}
type alias Particle =
    { x : Float
    , y : Float
    , vx : Float
    , vy : Float
    , gravity : Float
    , colour : Color
    , size : Float
    , ms : Float
    , delay : Float
    }


tick : Float -> List Particle -> List Particle
tick dt =
    List.filterMap
        (\p ->
            if p.delay > 0 then
                Just { p | delay = p.delay - dt }

            else if p.ms - dt <= 0 then
                Nothing

            else
                let
                    t =
                        dt / 1000
                in
                Just
                    { p
                        | x = p.x + p.vx * t
                        , y = p.y + p.vy * t
                        , vy = p.vy + p.gravity * t
                        , ms = p.ms - dt
                    }
        )


{-| A spread in [-1, 1] from an index, the same every time. -}
spread : Int -> Float
spread k =
    let
        v =
            sin (toFloat k * 12.9898) * 43758.5453
    in
    (v - toFloat (floor v)) * 2 - 1


{-| A particle thrown from one point to land on another after `secs`. -}
arc : ( Float, Float ) -> ( Float, Float ) -> Float -> Float -> Particle -> Particle
arc ( x0, y0 ) ( x1, y1 ) secs gravity p =
    { p
        | x = x0
        , y = y0
        , vx = (x1 - x0) / secs
        , vy = (y1 - y0 - 0.5 * gravity * secs * secs) / secs
        , gravity = gravity
        , ms = secs * 1000
    }


blank : Color -> Float -> Particle
blank colour size =
    { x = 0, y = 0, vx = 0, vy = 0, gravity = 0, colour = colour, size = size, ms = 500, delay = 0 }


puff : Int -> ( Float, Float ) -> Color -> List Particle
puff n ( x, y ) colour =
    List.range 0 (n - 1)
        |> List.map
            (\k ->
                (blank colour 2)
                    |> (\q ->
                        { q
                            | x = x + 6 * spread k
                        , y = y
                        , vx = 30 * spread (k + 7)
                        , vy = -35 - 20 * abs (spread (k + 3))
                        , gravity = 160
                        , ms = 450
                        , delay = toFloat k * 20
                        }
                       )
            )


sparkle : Int -> ( Float, Float ) -> Float -> Color -> List Particle
sparkle n ( x, y ) delay colour =
    List.range 0 (n - 1)
        |> List.map
            (\k ->
                (blank colour 1)
                    |> (\q ->
                        { q
                            | x = x + 9 * spread (k + 11)
                        , y = y + 6 * spread (k + 5)
                        , vy = -14
                        , ms = 600
                        , delay = delay + toFloat k * 60
                        }
                       )
            )


centre : Int -> ( Float, Float )
centre slot =
    let
        r =
            Layout.slotRect slot
    in
    ( toFloat r.x + toFloat r.w / 2, toFloat r.y + toFloat r.h / 2 )


{-| The top of the compost heap, where pulled weeds land. -}
compost : ( Float, Float )
compost =
    ( 111, 140 )


{-| Where the basket sits in the bottom band. -}
basket : ( Float, Float )
basket =
    ( 14, 292 )


{-| The particles for C doing a job at a slot; `hand` is where her hands are. -}
forJob : Job -> Int -> ( Float, Float ) -> Color -> List Particle
forJob job slot hand produce =
    let
        r =
            Layout.slotRect slot

        ( cx, cy ) =
            centre slot

        ground =
            ( cx, toFloat (r.y + r.h - 4) )

        soilBrown =
            Color.rgb255 0x7B 0x56 0x36
    in
    case job of
        WaterJob ->
            List.range 0 11
                |> List.map
                    (\k ->
                        arc hand ( cx + 9 * spread k, cy + 6 * spread (k + 4) ) 0.35 260 (blank (Color.rgb255 0x8F 0xC0 0xE8) 1)
                            |> (\p -> { p | delay = toFloat k * 40 })
                    )

        SowJob ->
            puff 6 ground soilBrown

        HarvestJob ->
            sparkle 6 ( cx, cy ) 0 (Color.rgb255 0xFF 0xF6 0xC0)
                ++ [ arc ( cx, cy ) basket 0.7 420 (blank produce 3) |> (\p -> { p | delay = 300 }) ]

        -- each dandelion comes up with a puff of soil and is tossed onto the compost
        WeedJob ->
            puff 6 ground soilBrown
                ++ (List.range 0 2
                        |> List.concatMap
                            (\k ->
                                let
                                    from =
                                        ( cx + 5 * spread k, cy + 4 )

                                    to =
                                        ( compost |> Tuple.first |> (+) (4 * spread (k + 3)), Tuple.second compost )

                                    toss offset colour size =
                                        arc (Tuple.mapSecond ((+) offset) from) (Tuple.mapSecond ((+) offset) to) 0.65 380 (blank colour size)
                                            |> (\p -> { p | delay = toFloat k * 200 })
                                in
                                [ toss 0 (Color.rgb255 0x4E 0x8A 0x34) 3
                                , toss -2 (Color.rgb255 0xF6 0xD2 0x3A) 2
                                ]
                                    ++ (puff 3 to (Color.rgb255 0x6A 0x5A 0x3A) |> List.map (\p -> { p | delay = toFloat k * 200 + 650 }))
                            )
                   )

        -- each slug is picked off and flung over the wall
        SlugJob ->
            List.range 0 2
                |> List.concatMap
                    (\k ->
                        let
                            from =
                                ( cx + 5 * spread k, cy + 4 )

                            to =
                                ( -6, cy - 10 + 6 * spread (k + 5) )

                            fling dx colour =
                                arc (Tuple.mapFirst ((+) dx) from) (Tuple.mapFirst ((+) dx) to) 0.6 300 (blank colour 2)
                                    |> (\p -> { p | delay = toFloat k * 220 })
                        in
                        [ fling 0 (Color.rgb255 0xC8 0x6A 0x2A), fling 2 (Color.rgb255 0xC8 0x6A 0x2A), fling -1 (Color.rgb255 0x5A 0x30 0x18) ]
                    )

        TendJob _ ->
            sparkle 8 ( cx, cy ) 0 (Color.rgb255 0xFF 0xE8 0x80)

        CoverJob ->
            puff 8 ( cx, cy ) (Color.rgb255 0xF4 0xF4 0xEC)

        UncoverJob ->
            puff 8 ( cx, cy ) (Color.rgb255 0xF4 0xF4 0xEC)

        ClearJob ->
            puff 6 ground (Color.rgb255 0x8A 0x7C 0x6C)
                ++ [ arc ( cx, cy ) ( cx - 24, cy + 12 ) 0.5 380 (blank (Color.rgb255 0x6A 0x5C 0x4C) 3) ]


{-| A shower of birthday confetti across the whole garden, `batch` varying the pattern.
Pieces start above the top band at staggered times and drift down slowly.
-}
confetti : Int -> List Particle
confetti batch =
    let
        colours =
            [ Color.rgb255 0xE8 0x4A 0x5A, Color.rgb255 0xF6 0xC8 0x30, Color.rgb255 0x5A 0xB8 0xE8, Color.rgb255 0x7C 0xC8 0x50, Color.rgb255 0xF0 0x8A 0xC0, Color.rgb255 0xF4 0xEC 0xD8, Color.rgb255 0xB0 0x70 0xE0 ]

        u k =
            (spread k + 1) / 2
    in
    List.range 0 59
        |> List.map
            (\j ->
                let
                    k =
                        batch * 61 + j
                in
                { x = 180 * u k
                , y = -6 - 20 * u (k + 7)
                , vx = 14 * spread (k + 3)
                , vy = 18 + 26 * u (k + 11)
                , gravity = 10
                , colour = List.drop (modBy 7 (k * 3 + batch)) colours |> List.head |> Maybe.withDefault Color.white
                , size =
                    if modBy 3 k == 0 then
                        1

                    else
                        2
                , ms = 9000
                , delay = 2500 * u (k + 17)
                }
            )


{-| When the crop lands in the basket: a little burst there. -}
forHarvestLanding : List Particle
forHarvestLanding =
    sparkle 5 basket 1000 (Color.rgb255 0xFF 0xF6 0xC0)


{-| A plant that grew a stage overnight sparkles at dawn. -}
forGrowth : Float -> Int -> List Particle
forGrowth delay slot =
    sparkle 5 (centre slot) delay (Color.rgb255 0xD8 0xF0 0x90)


{-| Rain across the garden through the night. -}
rain : Float -> List Particle
rain heavy =
    List.range 0 (round (40 * heavy) - 1)
        |> List.map
            (\k ->
                (blank (Color.rgba 0.75 0.85 0.95 0.8) 1)
                    |> (\q ->
                        { q
                            | x = 90 + 100 * spread k
                        , y = 34 + 10 * spread (k + 3)
                        , vx = -30
                        , vy = 260
                        , ms = 750
                        , delay = toFloat k * 1300 / (40 * heavy)
                        }
                       )
            )
