module Render.Scene exposing (Overlay, skyColour, view)

{-| Draws the garden. Plants, soil and the family come from the generated sprite
sheets (`Render.Sprites`); until a sheet has loaded, that part is drawn with flat
rectangles. Season colours come from `content/palettes.json`.
-}

import Canvas exposing (Renderable, rect, shapes, text, texture)
import Canvas.Settings exposing (fill)
import Canvas.Settings.Text as T
import Color exposing (Color)
import Dict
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
import Ui.Fx exposing (Particle)
import Ui.Layout as Layout


palette : GameState -> Palette
palette s =
    Content.paletteFor (Step.currentSeason s).id s.content


skyColour : GameState -> Color
skyColour s =
    (palette s).sky


{-| What the UI adds over the garden: the family, particles, the slots with jobs
queued, the daylight those jobs have taken, how dark the night is (0 to 1), and
whether the basket is bouncing.
-}
type alias Overlay =
    { people : List Figure
    , particles : List Particle
    , queued : List Int
    , reserved : Int
    , night : Float
    , basketBounce : Bool
    }


view : Sprites -> Overlay -> Maybe Int -> GameState -> List Renderable
view sprites overlay picker s =
    List.concat
        [ background sprites s
        , List.indexedMap (slotView sprites s) s.slots |> List.concat
        , jobIcons sprites overlay s
        , family sprites overlay.people
        , particlesView overlay.particles
        , weatherView s
        , nightView overlay.night
        , hud s
        , pickerView picker s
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

                        Just job ->
                            icon x y job

                        Nothing ->
                            []
            )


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
                    (if lit then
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
    , text [ T.font { size = 7, family = "monospace" }, T.align T.Center, fill (Color.rgb255 0xF4 0xEC 0xD8) ] ( 15, 312 ) (String.fromInt picked)
    , text [ T.font { size = 6, family = "monospace" }, T.align T.Left, fill (Color.rgb255 0xF4 0xEC 0xD8) ] ( 33, 286 ) "Daylight"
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
           , text [ T.font { size = 8, family = "monospace" }, T.align T.Center, fill (Color.rgb255 0x2C 0x22 0x18) ] ( toFloat b.x + toFloat b.w / 2, toFloat b.y + 17 ) "Next week"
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

        -- a 24 x 40 plant cell: its soil line (row 37) sits on tile row 22, so tall
        -- crops reach up over the bed behind
        plantAt row column =
            Sprites.plant row column sprites
                |> Maybe.map (\t -> texture [] ( x + inset, y + inset + 22 - 37 ) t)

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
