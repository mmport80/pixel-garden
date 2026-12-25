module Sim.Step exposing (apply, currentSeason, helpfulHint, moistureAt, nextJob, pickAt, placeAt, step, weeksToReady)

{-| The whole simulation. Pure: no ports, no browser packages.

Each week, in order: the weather arrives from last week's forecast, the soil
dries and gets wet, then each plant is checked for rot, frost, wind and blight,
and finally it thirsts or grows.
-}

import Array exposing (Array)
import Content exposing (Plant, Rules, Season)
import Dict
import Sim.Calendar as Calendar
import Sim.Garden as Garden exposing (Place(..))
import Sim.Life as Life
import Sim.Jobs as Jobs
import Sim.Meter as Meter
import Sim.Plants as Plants
import Sim.Rng as Rng
import Sim.State exposing (..)
import Sim.Weather as Weather exposing (Weather(..))


currentSeason : GameState -> Season
currentSeason s =
    Calendar.seasonFor s.content.seasons s.week


placeAt : Place -> GameState -> PlaceState
placeAt place s =
    List.drop (Garden.placeIndex place) s.places
        |> List.head
        |> Maybe.withDefault { moisture = 0, covered = False, soggyWeeks = 0, coveredSunnyWeeks = 0 }


moistureAt : Place -> GameState -> Int
moistureAt place s =
    (placeAt place s).moisture


updatePlace : Place -> (PlaceState -> PlaceState) -> GameState -> GameState
updatePlace place f s =
    { s | places = List.indexedMap (\j p -> ifIndex j (Garden.placeIndex place) (f p) p) s.places }


ifIndex : Int -> Int -> a -> a -> a
ifIndex j target yes no =
    if j == target then
        yes

    else
        no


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

                ( Fleece, Just _ ) ->
                    toggleCover i s

                ( Hands, Just (Occupied ps) ) ->
                    if Jobs.available s ps then
                        doJob i ps s

                    else
                        harvest i ps s

                ( Hands, Just (Dead _) ) ->
                    ( setSlot i Empty s, [ SlotCleared i ] )

                ( Hands, Just Empty ) ->
                    ( s, [ NothingToPick i ] )

                -- Seeds on an empty slot opens the picker in the UI; the sow is a separate action.
                _ ->
                    ( s, [] )

        Sow i plantId ->
            if s.daylight <= 0 then
                ( s, [ NoDaylight ] )

            else
                spend (sow i plantId s) |> thenRequests

        KeepPottering ->
            ( { s | finished = False, pottering = True }, [] )

        Tend i ->
            if s.daylight <= 0 then
                ( s, [ NoDaylight ] )

            else
                case nextJob s i of
                    Just SowJob ->
                        -- sowing needs a choice of seed: the UI opens the picker and sends Sow
                        ( s, [ NothingToDo i ] )

                    Just job ->
                        spend (doTend i job s) |> thenRequests

                    Nothing ->
                        ( s, [ NothingToDo i ] )

        EndWeek ->
            if s.finished then
                ( s, [] )

            else
                startWeek s


slotAt : Int -> GameState -> Maybe Slot
slotAt i s =
    List.drop i s.slots |> List.head


{-| How the plant in slot i is gathered: "pick", "cut" or "deadhead". -}
pickAt : GameState -> Int -> String
pickAt s i =
    case slotAt i s of
        Just (Occupied ps) ->
            Content.plantById ps.plant s.content |> Maybe.map .pick |> Maybe.withDefault "pick"

        _ ->
            "pick"


setSlot : Int -> Slot -> GameState -> GameState
setSlot i slot s =
    { s | slots = List.indexedMap (\j old -> ifIndex j i slot old) s.slots }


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



-- JOBS


{-| Do a gardener's job: +1 meter, and the plant keeps the bonus for its harvest.
-}
doJob : Int -> PlantState -> GameState -> ( GameState, List GameEvent )
doJob i ps s =
    case Content.plantById ps.plant s.content of
        Just plant ->
            award 1 ( setSlot i (Occupied { ps | jobDone = True }) s, [ JobDone i plant.id ] )

        Nothing ->
            ( s, [] )



-- WATERING AND COVER


thenRequests : ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
thenRequests ( s, events ) =
    let
        ( s2, more ) =
            Life.checkRequests s
    in
    ( s2, events ++ more )


{-| One hour of daylight for a job that happened (a sow or tend that did nothing costs nothing). -}
spend : ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
spend ( s, events ) =
    if List.isEmpty events then
        ( s, events )

    else
        ( { s | daylight = max 0 (s.daylight - 1) }, events )


{-| The job a slot needs most, most urgent first (docs/04-core-loop.md). Nothing when
there is nothing useful to do there.
-}
nextJob : GameState -> Int -> Maybe Job
nextJob s i =
    let
        place =
            Garden.placeOf i

        p =
            placeAt place s

        bed =
            case place of
                Bed _ ->
                    True

                _ ->
                    False

        cap =
            case place of
                Greenhouse ->
                    s.content.rules.greenhouseMaxWater

                _ ->
                    s.content.rules.maxMoisture

        frostComing =
            Weather.isChilly s.forecast

        -- rain on soil that is already waterlogged: seedlings rot unless the bed is covered
        rotComing =
            (s.forecast == Drizzle || s.forecast == HeavyRain) && p.moisture >= s.content.rules.maxMoisture

        driesOut plant =
            (weatherOnPlace s.content.rules (Calendar.seasonFor s.content.seasons (s.week + 1)) s.forecast (Garden.placeIndex place) p).moisture < plant.waterNeed
    in
    case slotAt i s of
        Just (Dead _) ->
            Just ClearJob

        Just Empty ->
            Just SowJob

        Just Weedy ->
            Just WeedJob

        Just (Occupied ps) ->
            case Content.plantById ps.plant s.content of
                Nothing ->
                    Nothing

                Just plant ->
                    let
                        stage =
                            Plants.stage plant ps.points

                        seedling =
                            stage == Seed || stage == Sprout

                        exposed =
                            not plant.frostProof && (plant.tender || seedling)

                        mightRot =
                            not plant.rotProof && seedling

                        -- a gale flattens tall plants that are grown and not tied in
                        mightBlow =
                            s.forecast == Gale && plant.tall && (stage == Mature || stage == Ready) && not (Jobs.tiedIn ps plant)
                    in
                    if ps.blighted || stage == Ready then
                        Just HarvestJob

                    else if ps.slugs then
                        Just SlugJob

                    else if ps.weeds then
                        Just WeedJob

                    else if Jobs.available s ps then
                        plant.job |> Maybe.map TendJob

                    else if bed && not p.covered && ((frostComing && exposed) || (rotComing && mightRot) || mightBlow) then
                        Just CoverJob

                    else if bed && p.covered && not frostComing && not rotComing && s.forecast /= Gale then
                        Just UncoverJob

                    -- water when it is low now, or when the forecast week will dry it below
                    -- what the plant needs, so a careful gardener's plants never droop
                    else if (p.moisture <= plant.waterNeed || driesOut plant) && p.moisture < cap then
                        Just WaterJob

                    else
                        Nothing

        Nothing ->
            Nothing


{-| What the hint button says: always something useful. A warning comes first (frost,
gale, blight, parched, going over); failing that, the most pressing job in the garden,
naming the crop; then sowing, if anything can go in now; and if the garden really is
fine, a word that it is and that the next week can come. Lines are in hints.json under
`job-*`, `sow` and `rest`; `{crop}` is the crop's name.
-}
helpfulHint : GameState -> Maybe String
helpfulHint s =
    let
        line id =
            s.content.hints |> List.filter (\h -> h.id == id) |> List.head |> Maybe.map .text

        rank job =
            case job of
                HarvestJob ->
                    0

                CoverJob ->
                    1

                SlugJob ->
                    2

                WeedJob ->
                    3

                WaterJob ->
                    4

                TendJob _ ->
                    5

                ClearJob ->
                    6

                UncoverJob ->
                    7

                SowJob ->
                    8

        jobId i job =
            case job of
                HarvestJob ->
                    if pickAt s i == "pick" then
                        "job-harvest"

                    else
                        "job-" ++ pickAt s i

                CoverJob ->
                    "job-cover"

                SlugJob ->
                    "job-slugs"

                WeedJob ->
                    if slotAt i s == Just Weedy then
                        "job-weeds-empty"

                    else
                        "job-weeds"

                WaterJob ->
                    "job-water"

                TendJob _ ->
                    "job-tend"

                ClearJob ->
                    "job-clear"

                UncoverJob ->
                    "job-uncover"

                SowJob ->
                    "sow"

        cropName i =
            case slotAt i s of
                Just (Occupied ps) ->
                    Content.plantById ps.plant s.content |> Maybe.map (.name >> String.toLower)

                Just (Dead id) ->
                    Content.plantById id s.content |> Maybe.map (.name >> String.toLower)

                _ ->
                    Nothing

        season =
            (currentSeason s).id

        canSow =
            List.any (\pl -> List.member season pl.sowSeasons) s.content.plants

        jobs =
            List.range 0 (List.length s.slots - 1)
                |> List.filterMap (\i -> nextJob s i |> Maybe.map (\j -> ( rank j, i, j )))
                |> List.filter (\( _, _, j ) -> j /= SowJob || canSow)
                |> List.sortBy (\( r, i, _ ) -> r * 100 + i)
                |> List.head
    in
    case Life.topHint s of
        Just h ->
            Just h.text

        Nothing ->
            case jobs of
                Just ( _, i, job ) ->
                    line (jobId i job)
                        |> Maybe.map (String.replace "{crop}" (cropName i |> Maybe.withDefault "plants"))

                Nothing ->
                    line "rest"


doTend : Int -> Job -> GameState -> ( GameState, List GameEvent )
doTend i job s =
    let
        m =
            s.content.meter
    in
    case ( job, slotAt i s ) of
        ( HarvestJob, Just (Occupied ps) ) ->
            harvest i ps s

        ( ClearJob, Just (Dead _) ) ->
            ( setSlot i Empty s, [ SlotCleared i ] )

        ( SlugJob, Just (Occupied ps) ) ->
            award m.slugsPicked ( setSlot i (Occupied { ps | slugs = False }) s, [ SlugsPicked i ps.plant ] )

        ( WeedJob, Just (Occupied ps) ) ->
            award m.weeded ( setSlot i (Occupied { ps | weeds = False }) s, [ Weeded i ps.plant ] )

        ( WeedJob, Just Weedy ) ->
            award m.weeded ( setSlot i Empty s, [ Weeded i "" ] )

        ( TendJob _, Just (Occupied ps) ) ->
            doJob i ps s

        ( CoverJob, _ ) ->
            toggleCover i s

        ( UncoverJob, _ ) ->
            toggleCover i s

        ( WaterJob, _ ) ->
            soak i s

        _ ->
            ( s, [] )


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
    ( updatePlace place (\p -> { p | moisture = new }) s, [ BedWatered ] )


{-| A proper watering, as a job: the whole place, to the brim in summer when it will
dry, and to one short of waterlogged otherwise, so watering never causes rot.
-}
soak : Int -> GameState -> ( GameState, List GameEvent )
soak i s =
    let
        place =
            Garden.placeOf i

        cap =
            case place of
                Greenhouse ->
                    s.content.rules.greenhouseMaxWater

                _ ->
                    s.content.rules.maxMoisture

        -- in summer to the brim, which a sunny greenhouse week (2 lost) still leaves
        -- at 2, enough for tomatoes; otherwise one short, so it never sits sodden
        target =
            if (currentSeason s).id == "summer" then
                cap

            else
                cap - 1

        new =
            max (min cap (moistureAt place s + 1)) target
    in
    ( updatePlace place (\p -> { p | moisture = new }) s, [ BedWatered ] )


{-| Fleece goes on or off a whole bed. Greenhouse and windowsill have none.
-}
toggleCover : Int -> GameState -> ( GameState, List GameEvent )
toggleCover i s =
    case Garden.placeOf i of
        Bed j ->
            let
                now =
                    not (placeAt (Bed j) s).covered
            in
            ( updatePlace (Bed j) (\p -> { p | covered = now }) s, [ BedCovered j now ] )

        _ ->
            ( s, [] )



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
                    , flattened = False
                    , blighted = False
                    , jobDone = False
                    , weeds = False
                    , slugs = False
                    }
            in
            ( setSlot i (Occupied ps) s, [ PlantSown i plant.id ] )

        _ ->
            ( s, [] )


{-| A flattened or blighted crop is worth half. A blighted crop can be picked
at any stage, and is then cleared, because it would die anyway.
-}
harvest : Int -> PlantState -> GameState -> ( GameState, List GameEvent )
harvest i ps s =
    case Content.plantById ps.plant s.content of
        Just plant ->
            if ps.blighted || Plants.stage plant ps.points == Ready then
                let
                    first =
                        not (Dict.member plant.id s.harvests)

                    base =
                        (if ps.flattened || ps.blighted then
                            max 1 (plant.harvestMeter // 2)

                         else
                            plant.harvestMeter
                        )
                            + (if ps.jobDone then Jobs.harvestBonus plant else 0)

                    value =
                        base
                            + (if first then
                                s.content.meter.firstHarvestBonus

                               else
                                0
                              )

                    picked =
                        { s
                            | harvests = Dict.update plant.id (Maybe.withDefault 0 >> (+) 1 >> Just) s.harvests
                            , bestHarvest = bestOf ( plant.id, value ) s.bestHarvest
                        }

                    after =
                        if ps.regrowsLeft > 0 && not ps.blighted then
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
                ( s, [ NotReadyYet i plant.id (weeksToReady i ps plant s) ] )

        Nothing ->
            ( s, [] )



{-| About how many weeks until a plant is ready, at this season's growth rate
where it stands; only for telling the player, never for the rules.
-}
weeksToReady : Int -> PlantState -> Plant -> GameState -> Int
weeksToReady i ps plant s =
    let
        place =
            Garden.placeOf i

        rate =
            Plants.weeklyGrowth s.content.rules place (placeAt place s).covered (currentSeason s) ps

        left =
            Plants.totalPoints plant - ps.points
    in
    if rate <= 0 then
        99

    else
        max 1 (ceiling (left / rate))



-- THE WEEKLY STEP


{-| Moisture lost in one week to evaporation. Outdoor beds dry only in summer;
the greenhouse and windowsill dry every week except in the cold months
(`indoorDrying` in seasons.json), when a glasshouse barely needs watering.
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
            if season.indoorDrying then
                rules.greenhouseDrop

            else
                0

        Windowsill ->
            if season.indoorDrying then
                rules.windowsillDrop

            else
                0


rainWater : Rules -> Weather -> Int
rainWater rules weather =
    case weather of
        Drizzle ->
            rules.drizzleWater

        HeavyRain ->
            rules.heavyRainWater

        Snow ->
            rules.snowWater

        _ ->
            0


{-| What one week of weather does to a place's soil.
-}
weatherOnPlace : Rules -> Season -> Weather -> Int -> PlaceState -> PlaceState
weatherOnPlace rules season weather j p =
    let
        place =
            Garden.placeFromIndex j

        outdoorBed =
            case place of
                Bed _ ->
                    True

                _ ->
                    False

        openBed =
            outdoorBed && not p.covered

        springOrSummer =
            List.member season.id [ "early_spring", "main_sowing", "summer" ]

        evaporation =
            weeklyDrop rules season place

        sunnyDrop =
            if weather == Sunny && season.id == "summer" && (openBed || place == Greenhouse) then
                rules.sunnyExtraDrop

            else
                0

        rain =
            if openBed then
                rainWater rules weather

            else
                0

        coveredSunny =
            if p.covered && outdoorBed && weather == Sunny && springOrSummer then
                p.coveredSunnyWeeks + 1

            else
                0

        -- hot under the fleece: the plants go thirsty
        heat =
            if coveredSunny >= rules.coverSunnyWeeks then
                rules.coverSunnyDrop

            else
                0

        wetted =
            max 0 (min rules.maxMoisture (p.moisture - evaporation - sunnyDrop - heat + rain))

        -- waterlogged soil drains a step in a week without rain, so only a run of
        -- wet weeks keeps it sodden (and covering a soaked bed lets it drain)
        moisture =
            if rain == 0 && outdoorBed && wetted >= rules.maxMoisture then
                rules.maxMoisture - 1

            else
                wetted

        soggy =
            if moisture >= rules.maxMoisture then
                p.soggyWeeks + 1

            else
                0
    in
    { p | moisture = moisture, soggyWeeks = soggy, coveredSunnyWeeks = coveredSunny }


{-| Everything that is decided for one week, before the plants are checked.
-}
type alias WeekCtx =
    { season : Season
    , weather : Weather
    , blightDay : Bool

    -- four random numbers per slot: rot, frost, wind, blight
    , rolls : Array Float

    -- two more per slot for the small needs: weeds, slugs; and whether it rained
    , needRolls : Array Float
    , rainy : Bool
    }


startWeek : GameState -> ( GameState, List GameEvent )
startWeek s0 =
    let
        week =
            s0.week + 1

        -- this week's weather is last week's forecast; the one after is rolled now
        s1 =
            { s0
                | week = week
                , tick = 0
                , meterDrop = 0
                , weather = s0.forecast
                , past = List.take 2 (s0.weather :: s0.past)
            }

        ( nextForecast, rng1 ) =
            Weather.roll s1.content (week + 1) (s1.weather :: s1.past) s1.rng

        s2 =
            { s1 | forecast = nextForecast, rng = rng1 }

        season =
            currentSeason s2

        rules =
            s2.content.rules

        rainy =
            s2.weather == Drizzle || s2.weather == HeavyRain

        rainWeeks =
            if rainy then
                s2.rainWeeks + 1

            else
                0

        mistNow =
            season.id == "summer" && rainWeeks >= rules.blightRainWeeks

        -- the soil first
        s3 =
            { s2
                | places =
                    List.indexedMap (weatherOnPlace rules season s2.weather) s2.places
                , rainWeeks = rainWeeks
                , mist = mistNow
                , daylight = season.daylight
            }

        ( rolls, rng2 ) =
            drawRolls (4 * Garden.slotCount) s3.rng

        -- drawn after the others, so the frost, wind and blight odds are as before
        ( needRolls, rng3 ) =
            drawRolls (2 * Garden.slotCount) rng2

        s4 =
            { s3 | rng = rng3 }

        ctx =
            { season = season
            , weather = s2.weather
            , blightDay = s2.mist
            , rolls = Array.fromList rolls
            , needRolls = Array.fromList needRolls
            , rainy = rainy
            }

        mistEvents =
            if mistNow && not s2.mist then
                [ MistRose ]

            else
                []

        ( slots, slotEvents, deltas ) =
            s4.slots
                |> List.indexedMap Tuple.pair
                |> List.foldl (growSlot s4 ctx) ( [], [], [] )

        s5 =
            { s4 | slots = List.reverse slots }

        ( s6, events ) =
            List.foldl award ( s5, WeekStarted week :: (mistEvents ++ slotEvents) ) deltas

        -- story beats, presents, cameos, the hint and the Show
        ( s7, lifeEvents ) =
            Life.afterWeek s6

        ended =
            week >= s7.content.rules.lastWeek && not s7.pottering
    in
    if ended then
        ( { s7 | finished = True }, events ++ lifeEvents ++ [ YearEnded ] )

    else
        ( s7, events ++ lifeEvents )


{-| The better of two harvests, by value.
-}
bestOf : ( String, Int ) -> Maybe ( String, Int ) -> Maybe ( String, Int )
bestOf new best =
    case best of
        Just ( _, v ) ->
            if v >= Tuple.second new then
                best

            else
                Just new

        Nothing ->
            Just new


{-| Draw `n` numbers in [0, 1), returning the new random state.
-}
drawRolls : Int -> Int -> ( List Float, Int )
drawRolls n rng0 =
    List.foldl
        (\_ ( acc, rng ) ->
            let
                ( f, rng2 ) =
                    Rng.float rng
            in
            ( f :: acc, rng2 )
        )
        ( [], rng0 )
        (List.range 1 n)
        |> (\( acc, rng ) -> ( List.reverse acc, rng ))


growSlot :
    GameState
    -> WeekCtx
    -> ( Int, Slot )
    -> ( List Slot, List GameEvent, List Int )
    -> ( List Slot, List GameEvent, List Int )
growSlot s ctx ( i, slot ) ( slots, events, deltas ) =
    case slot of
        Occupied ps ->
            case Content.plantById ps.plant s.content of
                Nothing ->
                    ( slot :: slots, events, deltas )

                Just plant ->
                    let
                        ( newSlot, evs, delta ) =
                            growPlant s ctx i plant ps
                    in
                    ( newSlot :: slots, events ++ evs, deltas ++ delta )

        -- bare soil in a bed grows weeds once things are growing
        Empty ->
            let
                bed =
                    case Garden.placeOf i of
                        Bed _ ->
                            True

                        _ ->
                            False

                roll =
                    Array.get (i * 2) ctx.needRolls |> Maybe.withDefault 1
            in
            if bed && ctx.season.growth >= s.content.rules.weedMinGrowth && roll < s.content.rules.emptyWeedChance then
                ( Weedy :: slots, events, deltas )

            else
                ( slot :: slots, events, deltas )

        _ ->
            ( slot :: slots, events, deltas )


{-| One plant for one week: the deaths first, then wind and blight, then thirst or growth.
-}
growPlant :
    GameState
    -> WeekCtx
    -> Int
    -> Plant
    -> PlantState
    -> ( Slot, List GameEvent, List Int )
growPlant s ctx i plant ps =
    let
        m =
            s.content.meter

        rules =
            s.content.rules

        place =
            Garden.placeOf i

        p =
            placeAt place s

        roll k =
            Array.get (i * 4 + k) ctx.rolls |> Maybe.withDefault 0.5

        openBed =
            case place of
                Bed _ ->
                    not p.covered

                _ ->
                    False

        stageNow =
            Plants.stage plant ps.points

        seedling =
            stageNow == Seed || stageNow == Sprout

        thirsty =
            p.moisture < plant.waterNeed

        fatal =
            if ps.blighted then
                Just Blighted

            else if thirsty && ps.drooped then
                Just Thirst

            else if not plant.rotProof && p.soggyWeeks >= rules.soggyWeeksToRot && seedling && roll 0 < rules.rotChance then
                Just Rotted

            else if openBed && Weather.isChilly ctx.weather && not plant.frostProof && (plant.tender || (seedling && roll 1 < rules.hardyFrostChance)) then
                Just Frosted

            else
                Nothing
    in
    case fatal of
        Just cause ->
            ( Dead ps.plant, [ PlantDied i ps.plant cause ], [ m.plantDied ] )

        Nothing ->
            let
                gale =
                    ctx.weather == Gale && openBed && plant.tall && not ps.flattened && (stageNow == Mature || stageNow == Ready) && roll 2 < (if Jobs.tiedIn ps plant then rules.flattenChance / 2 else rules.flattenChance)

                blightLands =
                    ctx.blightDay
                        && plant.blightProne
                        && place
                        /= Windowsill
                        && roll 3
                        < (if place == Greenhouse then rules.greenhouseBlightChance else rules.blightChance)

                damaged =
                    { ps
                        | flattened = ps.flattened || gale
                        , blighted = ps.blighted || blightLands
                    }

                damageEvents =
                    (if gale then
                        [ PlantFlattened i ps.plant ]

                     else
                        []
                    )
                        ++ (if blightLands then
                                [ PlantBlighted i ps.plant ]

                            else
                                []
                           )

                damageDeltas =
                    if gale then
                        [ m.flattened ]

                    else
                        []

                ( slot, evs, deltas ) =
                    tend s ctx i plant place p damaged
            in
            ( slot, damageEvents ++ evs, damageDeltas ++ deltas )


{-| Thirst or growth for a plant that survived the week's damage.
-}
tend :
    GameState
    -> WeekCtx
    -> Int
    -> Plant
    -> Place
    -> PlaceState
    -> PlantState
    -> ( Slot, List GameEvent, List Int )
tend s ctx i plant place p ps =
    let
        m =
            s.content.meter

        rules =
            s.content.rules
    in
    if p.moisture < plant.waterNeed then
        ( Occupied { ps | drooped = True }, [ PlantDrooped i ps.plant ], [ m.thirsty ] )

    else
        let
            before =
                Plants.stage plant ps.points

            needRoll k =
                Array.get (i * 2 + k) ctx.needRolls |> Maybe.withDefault 0.5

            bed =
                case place of
                    Bed _ ->
                        True

                    _ ->
                        False

            -- weeds halve growth and slugs nibble it, until she deals with them
            growth =
                Plants.weeklyGrowth rules place p.covered ctx.season ps
                    * (if ps.weeds then
                        rules.weedGrowth

                       else
                        1
                      )
                    - (if ps.slugs then
                        rules.slugBite

                       else
                        0
                      )

            points =
                clamp 0
                    (Plants.pointCap place plant)
                    (if ps.outOfSeason then
                        ps.points + growth

                     else
                        Plants.byCalendar s.week plant (ps.points + growth)
                    )

            weeds =
                ps.weeds || (bed && ctx.season.growth >= rules.weedMinGrowth && needRoll 0 < rules.weedChance)

            slugs =
                ps.slugs || (bed && ctx.rainy && before /= Seed && (plant.slugProne || before == Sprout) && needRoll 1 < rules.slugChance)

            after =
                Plants.stage plant points

            readyWeeks =
                if before == Ready && after == Ready && not plant.neverOver then
                    ps.readyWeeks + 1

                else
                    0

            grown =
                { ps | points = points, drooped = False, readyWeeks = readyWeeks, weeds = weeds, slugs = slugs }
        in
        if readyWeeks >= Plants.keeps rules plant then
            ( Dead ps.plant, [ PlantDied i ps.plant GoneOver ], [ m.plantDied ] )

        else if before == Seed && after /= Seed then
            ( Occupied grown, [ PlantSprouted i ps.plant ], [ m.sprout ] )

        else
            ( Occupied grown, [], [] )
