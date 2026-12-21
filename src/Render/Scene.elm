module Render.Scene exposing (skyColour, view)

{-| Placeholder drawing with flat rectangles until the sprite sheets arrive.
Season colours come from `content/palettes.json`.
-}

import Canvas exposing (Renderable, rect, shapes, text)
import Canvas.Settings exposing (fill)
import Canvas.Settings.Text as T
import Color exposing (Color)
import Content exposing (Palette)
import Sim.Calendar as Calendar
import Sim.Garden as Garden
import Sim.Plants as Plants
import Sim.State exposing (..)
import Sim.Step as Step
import Ui.Layout as Layout


palette : GameState -> Palette
palette s =
    Content.paletteFor (Step.currentSeason s).id s.content


skyColour : GameState -> Color
skyColour s =
    (palette s).sky


view : Maybe Int -> GameState -> List Renderable
view picker s =
    List.concat
        [ background s
        , List.indexedMap (slotView s) s.slots |> List.concat
        , hud s
        , pickerView picker s
        , toolbar s
        ]



-- GROUNDS


background : GameState -> List Renderable
background s =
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



-- SLOTS


slotView : GameState -> Int -> Slot -> List Renderable
slotView s i slot =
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

        soil =
            shapes [ fill pal.soil ] [ rect ( x, y ) 24 24 ]

        -- wet and dry must read without colour: waterlogged shows puddles, dry shows cracks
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
    soil
        :: moistureMarks
        ++ (case slot of
                Empty ->
                    []

                Dead _ ->
                    [ shapes [ fill (Color.rgb255 0x70 0x60 0x50) ] [ rect ( x + 8, y + 14 ) 8 4 ] ]

                Occupied ps ->
                    case Content.plantById ps.plant s.content of
                        Nothing ->
                            []

                        Just plant ->
                            plantShapes x y ps.drooped (Plants.stage plant ps.points) plant.colour pal.foliage
           )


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

        meterW =
            toFloat (s.meter - 10) / 90 * 164
    in
    [ shapes [ fill (Color.rgba 0 0 0 0.35) ] [ rect ( 0, 0 ) 180 30 ]
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Left ] ( 6, 12 ) label
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Right ] ( 174, 12 ) season.name
    , shapes [ fill (Color.rgb255 0x30 0x30 0x30) ] [ rect ( 8, 18 ) 164 6 ]
    , shapes [ fill (Color.rgb255 0xE0 0x50 0x60) ] [ rect ( 8, 18 ) meterW 6 ]
    ]


{-| The seed picker: every crop in `plants.json`, with out-of-season crops greyed.
-}
pickerView : Maybe Int -> GameState -> List Renderable
pickerView picker s =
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
                    [ shapes [ fill (Color.rgb255 0x3A 0x4A 0x34) ] [ rect ( toFloat r.x, toFloat r.y ) (toFloat r.w) (toFloat r.h) ]
                    , text
                        [ T.font { size = 8, family = "monospace" }
                        , T.align T.Left
                        , fill
                            (if inSeason then
                                Color.white

                             else
                                Color.rgb255 0x90 0x90 0x90
                            )
                        ]
                        ( toFloat r.x + 4, toFloat r.y + 8 )
                        plant.name
                    ]
            in
            [ shapes [ fill (Color.rgba 0.1 0.12 0.1 0.95) ] [ rect ( toFloat p.x, toFloat p.y ) (toFloat p.w) (toFloat p.h) ]
            , text [ T.font { size = 8, family = "monospace" }, T.align T.Left, fill Color.white ]
                ( toFloat p.x + 6, toFloat p.y + 12 )
                "Sow what?"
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
