module Sim.Step exposing (apply, currentSeason, moistureAt, step)

{-| The whole simulation. Pure: no ports, no browser packages.
-}

import Content exposing (Plant, Rules, Season)
import Dict
import Sim.Calendar as Calendar
import Sim.Garden as Garden exposing (Place(..))
import Sim.Meter as Meter
import Sim.Plants as Plants
import Sim.State exposing (..)


currentSeason : GameState -> Season
currentSeason s =
    Calendar.seasonFor s.content.seasons s.week


moistureAt : Place -> GameState -> Int
moistureAt place s =
    List.drop (Garden.placeIndex place) s.moisture
        |> List.head
        |> Maybe.withDefault 0


setMoisture : Place -> Int -> GameState -> GameState
setMoisture place n s =
    { s | moisture = List.indexedMap (\j old -> if j == Garden.placeIndex place then n else old) s.moisture }


{-| One simulation tick (a tenth of a second).
-}
step : GameState -> ( GameState, List GameEvent )
step s =
    if s.finished then
        ( s, [] )

    else if s.tick + 1 >= (currentSeason s).ticksPerWeek then
        startWeek s

    else
        ( { s | tick = s.tick + 1 }, [] )


{-| Apply one player action.
-}
apply : Action -> GameState -> ( GameState, List GameEvent )
apply action s =
    case action of
        SelectTool tool ->
            ( { s | tool = tool }, [] )

        TapSlot i ->
            case ( s.tool, slotAt i s ) of
                ( Can, Just _ ) ->
                    water i s

                ( Hands, Just (Occupied ps) ) ->
                    harvest i ps s

                ( Hands, Just (Dead _) ) ->
                    ( setSlot i Empty s, [ SlotCleared i ] )

                -- Seeds on an empty slot opens the picker in the UI; the sow is a separate action.
                _ ->
                    ( s, [] )

        Sow i plantId ->
            sow i plantId s


slotAt : Int -> GameState -> Maybe Slot
slotAt i s =
    List.drop i s.slots |> List.head


setSlot : Int -> Slot -> GameState -> GameState
setSlot i slot s =
    { s | slots = List.indexedMap (\j old -> if j == i then slot else old) s.slots }


{-| Change the meter and report what actually changed.
-}
award : Int -> ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
award delta ( s, events ) =
    if delta == 0 then
        ( s, events )

    else
        case Meter.change delta s of
            ( s2, 0 ) ->
                ( s2, events )

            ( s2, actual ) ->
                ( s2, events ++ [ MeterChanged actual ] )



-- WATERING


water : Int -> GameState -> ( GameState, List GameEvent )
water i s =
    let
        place =
            Garden.placeOf i

        cap =
            case place of
                Greenhouse ->
                    s.content.rules.greenhouseMaxWater

                _ ->
                    s.content.rules.maxMoisture

        new =
            min cap (moistureAt place s + 1)
    in
    ( setMoisture place new s, [ BedWatered ] )



-- SOWING AND HARVEST


sow : Int -> String -> GameState -> ( GameState, List GameEvent )
sow i plantId s =
    case ( slotAt i s, Content.plantById plantId s.content ) of
        ( Just Empty, Just plant ) ->
            let
                ps =
                    { plant = plant.id
                    , points = 0
                    , drooped = False
                    , readyWeeks = 0
                    , outOfSeason = not (List.member (currentSeason s).id plant.sowSeasons)
                    , regrowsLeft = plant.regrowPicks
                    }
            in
            ( setSlot i (Occupied ps) s, [ PlantSown i plant.id ] )

        _ ->
            ( s, [] )


harvest : Int -> PlantState -> GameState -> ( GameState, List GameEvent )
harvest i ps s =
    case Content.plantById ps.plant s.content of
        Just plant ->
            if Plants.stage plant ps.points == Ready then
                let
                    first =
                        not (Dict.member plant.id s.harvests)

                    value =
                        plant.harvestMeter
                            + (if first then
                                s.content.meter.firstHarvestBonus

                               else
                                0
                              )

                    picked =
                        { s
                            | harvests = Dict.update plant.id (Maybe.withDefault 0 >> (+) 1 >> Just) s.harvests
                        }

                    after =
                        if ps.regrowsLeft > 0 then
                            -- cut and come again: back to the stage that gives the next pick
                            setSlot i
                                (Occupied
                                    { ps
                                        | points = Plants.totalPoints plant - plant.regrowPoints
                                        , readyWeeks = 0
                                        , drooped = False
                                        , regrowsLeft = ps.regrowsLeft - 1
                                    }
                                )
                                picked

                        else
                            setSlot i Empty picked
                in
                award value ( after, [ CropHarvested i plant.id value ] )

            else
                ( s, [] )

        Nothing ->
            ( s, [] )



-- THE WEEKLY STEP


{-| Moisture lost in one week. Outdoor beds dry only in summer; the greenhouse
and windowsill dry every week.
-}
weeklyDrop : Rules -> Season -> Place -> Int
weeklyDrop rules season place =
    case place of
        Bed _ ->
            if season.id == "summer" then
                rules.summerEvaporation

            else
                0

        Greenhouse ->
            rules.greenhouseDrop

        Windowsill ->
            rules.windowsillDrop


startWeek : GameState -> ( GameState, List GameEvent )
startWeek s0 =
    let
        week =
            s0.week + 1

        s1 =
            { s0 | week = week, tick = 0, meterDrop = 0 }

        season =
            currentSeason s1

        s2 =
            { s1
                | moisture =
                    List.indexedMap
                        (\j m -> max 0 (m - weeklyDrop s1.content.rules season (Garden.placeFromIndex j)))
                        s1.moisture
            }

        ( slots, slotEvents, deltas ) =
            s2.slots
                |> List.indexedMap Tuple.pair
                |> List.foldl (growSlot s2 season) ( [], [], [] )

        s3 =
            { s2 | slots = List.reverse slots }

        ( s4, events ) =
            List.foldl award ( s3, WeekStarted week :: slotEvents ) deltas

        ended =
            week >= s4.content.rules.lastWeek
    in
    if ended then
        ( { s4 | finished = True }, events ++ [ YearEnded ] )

    else
        ( s4, events )


growSlot :
    GameState
    -> Season
    -> ( Int, Slot )
    -> ( List Slot, List GameEvent, List Int )
    -> ( List Slot, List GameEvent, List Int )
growSlot s season ( i, slot ) ( slots, events, deltas ) =
    case slot of
        Occupied ps ->
            case Content.plantById ps.plant s.content of
                Nothing ->
                    ( slot :: slots, events, deltas )

                Just plant ->
                    let
                        ( newSlot, evs, delta ) =
                            growPlant s season (Garden.placeOf i) i plant ps
                    in
                    ( newSlot :: slots, events ++ evs, deltas ++ delta )

        _ ->
            ( slot :: slots, events, deltas )


growPlant :
    GameState
    -> Season
    -> Place
    -> Int
    -> Plant
    -> PlantState
    -> ( Slot, List GameEvent, List Int )
growPlant s season place i plant ps =
    let
        m =
            s.content.meter

        thirsty =
            moistureAt place s < plant.waterNeed
    in
    if thirsty then
        if ps.drooped then
            ( Dead ps.plant, [ PlantDied i ps.plant Thirst ], [ m.plantDied ] )

        else
            ( Occupied { ps | drooped = True }, [ PlantDrooped i ps.plant ], [ m.thirsty ] )

    else
        let
            before =
                Plants.stage plant ps.points

            points =
                min (Plants.pointCap place plant)
                    (ps.points + Plants.weeklyGrowth s.content.rules place season ps)

            after =
                Plants.stage plant points

            readyWeeks =
                if before == Ready && after == Ready && not plant.neverOver then
                    ps.readyWeeks + 1

                else
                    0
        in
        if readyWeeks >= s.content.rules.goneOverWeeks then
            ( Dead ps.plant, [ PlantDied i ps.plant GoneOver ], [ m.plantDied ] )

        else if before == Seed && after /= Seed then
            ( Occupied { ps | points = points, drooped = False, readyWeeks = readyWeeks }
            , [ PlantSprouted i ps.plant ]
            , [ m.sprout ]
            )

        else
            ( Occupied { ps | points = points, drooped = False, readyWeeks = readyWeeks }, [], [] )
