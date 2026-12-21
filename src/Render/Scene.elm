module Render.Scene exposing (skyColour, view)

{-| Placeholder drawing with flat rectangles until the sprite sheets arrive.
Colours are provisional and move to `palettes.json` with the art.
-}

import Canvas exposing (Renderable, rect, shapes, text)
import Canvas.Settings exposing (fill)
import Canvas.Settings.Text as T
import Color exposing (Color)
import Content
import Sim.Calendar as Calendar
import Sim.Plants as Plants
import Sim.State exposing (..)
import Sim.Step as Step
import Ui.Layout as Layout


skyColour : GameState -> Color
skyColour s =
    case (Step.currentSeason s).id of
        "winter" ->
            Color.rgb255 0x8A 0x9B 0xB0

        "early_spring" ->
            Color.rgb255 0xA8 0xC8 0xD8

        "main_sowing" ->
            Color.rgb255 0xA8 0xD0 0xE0

        "summer" ->
            Color.rgb255 0x8F 0xC8 0xE8

        "autumn" ->
            Color.rgb255 0xD8 0xB8 0x80

        _ ->
            Color.rgb255 0x9A 0xA8 0xA0


view : GameState -> List Renderable
view s =
    List.concat
        [ [ shapes [ fill (skyColour s) ] [ rect ( 0, 0 ) 180 320 ]
          , shapes [ fill (Color.rgb255 0x5E 0x8C 0x4A) ] [ rect ( 0, 96 ) 180 168 ]
          , shapes [ fill (Color.rgb255 0x4A 0x34 0x28) ] [ rect ( 40, 126 ) 100 36 ]
          ]
        , List.indexedMap (slotView s) s.slots |> List.concat
        , hud s
        , toolbar s
        ]


slotView : GameState -> Int -> Slot -> List Renderable
slotView s i slot =
    let
        r =
            Layout.slotRect i

        cx =
            toFloat (r.x + 8)

        cy =
            toFloat (r.y + 8)

        moistureShade =
            Color.rgb255 (0x4A - s.moisture * 4) (0x34 - s.moisture * 2) (0x28 + s.moisture * 6)
    in
    shapes [ fill moistureShade ] [ rect ( toFloat r.x + 1, toFloat r.y + 1 ) 30 30 ]
        :: (case slot of
                Empty ->
                    []

                Dead _ ->
                    [ shapes [ fill (Color.rgb255 0x70 0x60 0x50) ] [ rect ( cx + 4, cy + 8 ) 8 4 ] ]

                Occupied ps ->
                    case Content.plantById ps.plant s.content of
                        Nothing ->
                            []

                        Just plant ->
                            plantShapes cx cy ps.drooped (Plants.stage plant ps.points)
           )


plantShapes : Float -> Float -> Bool -> Stage -> List Renderable
plantShapes x y drooped stage =
    let
        green =
            if drooped then
                Color.rgb255 0x9A 0x9A 0x50

            else
                Color.rgb255 0x3C 0x9A 0x3C

        tuber =
            Color.rgb255 0xD8 0xB0 0x60
    in
    case stage of
        Seed ->
            [ shapes [ fill tuber ] [ rect ( x + 6, y + 10 ) 4 3 ] ]

        Sprout ->
            [ shapes [ fill green ] [ rect ( x + 7, y + 8 ) 2 5 ] ]

        Growing ->
            [ shapes [ fill green ] [ rect ( x + 4, y + 4 ) 8 9 ] ]

        Mature ->
            [ shapes [ fill green ] [ rect ( x + 2, y + 1 ) 12 12 ] ]

        Ready ->
            [ shapes [ fill green ] [ rect ( x + 2, y + 1 ) 12 12 ]
            , shapes [ fill tuber ] [ rect ( x + 5, y + 11 ) 6 4 ]
            ]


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

        meterW =
            toFloat (s.meter - 10) / 90 * 164
    in
    [ shapes [ fill (Color.rgba 0 0 0 0.35) ] [ rect ( 0, 0 ) 180 30 ]
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Left ] ( 6, 12 ) label
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Right ] ( 174, 12 ) season.name
    , shapes [ fill (Color.rgb255 0x30 0x30 0x30) ] [ rect ( 8, 18 ) 164 6 ]
    , shapes [ fill (Color.rgb255 0xE0 0x50 0x60) ] [ rect ( 8, 18 ) meterW 6 ]
    ]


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
                , text
                    [ T.font { size = 8, family = "monospace" }
                    , T.align T.Center
                    , fill
                        (if selected then
                            Color.black

                         else
                            Color.white
                        )
                    ]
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
