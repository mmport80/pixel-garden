module Render.Scene exposing (skyColour, view)

{-| Draws the garden. Plants, soil and the family come from the generated sprite
sheets (`Render.Sprites`); until a sheet has loaded, that part is drawn with flat
rectangles. Season colours come from `content/palettes.json`.
-}

import Canvas exposing (Renderable, rect, shapes, text, texture)
import Canvas.Settings exposing (fill)
import Canvas.Settings.Text as T
import Color exposing (Color)
import Content exposing (Palette)
import Render.Sprites as Sprites exposing (Sprites)
import Sim.Calendar as Calendar
import Sim.Garden as Garden exposing (Place(..))
import Sim.Jobs as Jobs
import Sim.Plants as Plants
import Sim.State exposing (..)
import Sim.Step as Step
import Sim.Weather as Weather exposing (Weather(..))
import Ui.Actors exposing (Figure)
import Ui.Layout as Layout


palette : GameState -> Palette
palette s =
    Content.paletteFor (Step.currentSeason s).id s.content


skyColour : GameState -> Color
skyColour s =
    (palette s).sky


view : Sprites -> List Figure -> Maybe Int -> GameState -> List Renderable
view sprites people picker s =
    List.concat
        [ background sprites s
        , List.indexedMap (slotView sprites s) s.slots |> List.concat
        , family sprites people
        , weatherView s
        , hud s
        , pickerView picker s
        , toolbar s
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

{-| Frost and mist are drawn over the garden so they can be seen at a glance.
-}
weatherView : GameState -> List Renderable
weatherView s =
    let
        frosty =
            s.weather == Frost || s.weather == Snow

        frost =
            if frosty then
                [ shapes [ fill (Color.rgba 1 1 1 0.25) ] [ rect ( 0, 34 ) 180 192 ] ]

            else
                []

        mist =
            if s.mist then
                [ shapes [ fill (Color.rgba 0.7 0.72 0.7 0.3) ] [ rect ( 0, 34 ) 180 192 ] ]

            else
                []
    in
    frost ++ mist



-- SLOTS


slotView : Sprites -> GameState -> Int -> Slot -> List Renderable
slotView sprites s i slot =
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

        -- a 16 x 32 plant cell stands on the bottom of the tile and may reach above it
        plantAt row column =
            Sprites.plant row column sprites
                |> Maybe.map (\t -> texture [] ( x + inset + 4, y + inset + 24 - 31 ) t)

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
                                -- a small yellow mark: a job is due here
                                ++ (if Jobs.available s ps then
                                        [ shapes [ fill (Color.rgb255 0xF2 0xC9 0x4C) ] [ rect ( x + 19, y + 2 ) 4 4 ] ]

                                    else
                                        []
                                   )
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
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Left ] ( 6, 12 ) label
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Right ] ( 174, 12 ) season.name
    , shapes [ fill (Color.rgb255 0x30 0x30 0x30) ] [ rect ( 8, 18 ) 80 6 ]
    , shapes [ fill meterColour ] [ rect ( 8, 18 ) meterW 6 ]
    , text [ T.font { size = 8, family = "monospace" }, T.align T.Left ] ( 91, 24 ) (String.fromInt s.meter)
    , text [ T.font { size = 6, family = "monospace" }, T.align T.Right ] ( 174, 26 ) ("next: " ++ Weather.label s.forecast)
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

        Fleece ->
            "Fleece"
