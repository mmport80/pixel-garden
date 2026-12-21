module Sim.Step exposing (apply, currentSeason, step)

{-| The whole simulation. Pure: no ports, no browser packages.
-}

import Content exposing (Plant)
import Dict
import Sim.Calendar as Calendar
import Sim.Meter as Meter
import Sim.Plants as Plants
import Sim.State exposing (..)


currentSeason : GameState -> Content.Season
currentSeason s =
    Calendar.seasonFor s.content.seasons s.week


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
                ( Seeds, Just Empty ) ->
                    sow i s

                ( Can, Just _ ) ->
                    ( { s | moisture = min s.content.rules.maxMoisture (s.moisture + 1) }, [ BedWatered ] )

                ( Hands, Just (Occupied ps) ) ->
                    harvest i ps s

                ( Hands, Just (Dead _) ) ->
                    ( setSlot i Empty s, [ SlotCleared i ] )

                _ ->
                    ( s, [] )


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



-- SOWING AND HARVEST


sow : Int -> GameState -> ( GameState, List GameEvent )
sow i s =
    case List.head s.content.plants of
        Nothing ->
            ( s, [] )

        Just plant ->
            let
                ps =
                    { plant = plant.id
                    , points = 0
                    , drooped = False
                    , readyWeeks = 0
                    , outOfSeason = not (List.member (currentSeason s).id plant.sowSeasons)
                    }
            in
            ( setSlot i (Occupied ps) s, [ PlantSown i plant.id ] )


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

                    s1 =
                        { s
                            | harvests = Dict.update plant.id (Maybe.withDefault 0 >> (+) 1 >> Just) s.harvests
                        }
                            |> setSlot i Empty
                in
                award value ( s1, [ CropHarvested i plant.id value ] )

            else
                ( s, [] )

        Nothing ->
            ( s, [] )



-- THE WEEKLY STEP


startWeek : GameState -> ( GameState, List GameEvent )
startWeek s0 =
    let
        week =
            s0.week + 1

        s1 =
            { s0 | week = week, tick = 0, meterDrop = 0 }

        season =
            currentSeason s1

        evaporation =
            if season.id == "summer" then
                s1.content.rules.summerEvaporation

            else
                0

        s2 =
            { s1 | moisture = max 0 (s1.moisture - evaporation) }

        ( slots, slotEvents, deltas ) =
            s2.slots
                |> List.indexedMap Tuple.pair
                |> List.foldl (growSlot s2 season) ( [], [], [] )

        s3 =
            { s2 | slots = List.reverse slots }

        ( s4, events ) =
            List.foldl award ( s3, WeekStarted week :: slotEvents ) deltas
                |> (\( st, ev ) -> ( st, ev ))

        ended =
            week >= s4.content.rules.lastWeek
    in
    if ended then
        ( { s4 | finished = True }, events ++ [ YearEnded ] )

    else
        ( s4, events )


growSlot :
    GameState
    -> Content.Season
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
                            growPlant s season i plant ps
                    in
                    ( newSlot :: slots, events ++ evs, deltas ++ delta )

        _ ->
            ( slot :: slots, events, deltas )


growPlant :
    GameState
    -> Content.Season
    -> Int
    -> Plant
    -> PlantState
    -> ( Slot, List GameEvent, List Int )
growPlant s season i plant ps =
    let
        m =
            s.content.meter

        thirsty =
            s.moisture < plant.waterNeed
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
                min (Plants.totalPoints plant)
                    (ps.points + Plants.weeklyGrowth s.content.rules.outOfSeasonModifier season ps)

            after =
                Plants.stage plant points

            readyWeeks =
                if before == Ready && after == Ready then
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
