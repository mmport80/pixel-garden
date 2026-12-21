module SimTest exposing (suite)

import Content
import Dict
import Expect
import Fixtures exposing (fresh)
import Sim.Calendar as Calendar
import Sim.Garden as Garden exposing (Place(..))
import Sim.Meter as Meter
import Sim.Plants as Plants
import Sim.Rng as Rng
import Sim.Save as Save
import Sim.State exposing (..)
import Sim.Step as Step
import Test exposing (Test, describe, test)


{-| Run n ticks, collecting events.
-}
ticks : Int -> GameState -> ( GameState, List GameEvent )
ticks n s =
    List.foldl
        (\_ ( st, evs ) ->
            let
                ( st2, more ) =
                    Step.step st
            in
            ( st2, evs ++ more )
        )
        ( s, [] )
        (List.range 1 n)


{-| Apply an action and keep the state.
-}
act : Action -> GameState -> GameState
act a s =
    Step.apply a s |> Tuple.first


tap : Int -> GameState -> GameState
tap i =
    act (TapSlot i)


sow : Int -> String -> GameState -> GameState
sow i plantId =
    act (Sow i plantId)


withTool : Tool -> GameState -> GameState
withTool t s =
    { s | tool = t }


setMeter : Int -> GameState -> GameState
setMeter m s =
    { s | meter = m }


slotAt : Int -> GameState -> Slot
slotAt i s =
    List.drop i s.slots |> List.head |> Maybe.withDefault Empty


moistureOf : Place -> GameState -> Int
moistureOf place s =
    Step.placeAt place s |> .moisture


{-| 4 ticks per week in the fixtures.
-}
weeks : Int -> GameState -> ( GameState, List GameEvent )
weeks n =
    ticks (4 * n)


suite : Test
suite =
    describe "simulation"
        [ describe "hands always answer"
            [ test "hands on a growing plant says it isn't ready, with weeks to go" <|
                \_ ->
                    let
                        ( _, events ) =
                            fresh 6 |> sow 0 "potato" |> withTool Hands |> Step.apply (TapSlot 0)
                    in
                    case events of
                        [ NotReadyYet 0 "potato" w ] ->
                            Expect.greaterThan 0 w

                        _ ->
                            Expect.fail ("expected NotReadyYet, got " ++ Debug.toString events)
            , test "hands on an empty slot says there is nothing to pick" <|
                \_ ->
                    fresh 6
                        |> withTool Hands
                        |> Step.apply (TapSlot 0)
                        |> Tuple.second
                        |> Expect.equal [ NothingToPick 0 ]
            ]
        , describe "calendar"
            [ test "week 1 is 1 November" <|
                \_ -> Calendar.dateLabel 1 |> Expect.equal "1 November"
            , test "week 20 starts on 14 March" <|
                \_ -> Calendar.dateLabel 20 |> Expect.equal "14 March"
            , test "week 51 is 17 October" <|
                \_ -> Calendar.dateLabel 51 |> Expect.equal "17 October"
            ]
        , describe "garden layout"
            [ test "slots 0 to 14 are the five beds, three each" <|
                \_ ->
                    [ Garden.placeOf 0, Garden.placeOf 2, Garden.placeOf 14 ]
                        |> Expect.equal [ Bed 0, Bed 0, Bed 4 ]
            , test "slots 15 to 18 are the greenhouse" <|
                \_ -> Garden.placeOf 18 |> Expect.equal Greenhouse
            , test "slots 19 to 21 are the windowsill" <|
                \_ -> Garden.placeOf 21 |> Expect.equal Windowsill
            , test "a new garden has 22 slots and one moisture value per place" <|
                \_ ->
                    let
                        s =
                            fresh 6
                    in
                    Expect.all
                        [ \_ -> List.length s.slots |> Expect.equal Garden.slotCount
                        , \_ -> List.length s.places |> Expect.equal Garden.placeCount
                        ]
                        ()
            ]
        , describe "rng"
            [ test "is deterministic" <|
                \_ -> Rng.float (Rng.fromSeed 7) |> Expect.equal (Rng.float (Rng.fromSeed 7))
            , test "stays in [0, 1)" <|
                \_ ->
                    List.range 1 200
                        |> List.foldl (\_ ( acc, st ) -> Rng.float st |> (\( f, s ) -> ( f :: acc, s ))) ( [], Rng.fromSeed 1 )
                        |> Tuple.first
                        |> List.all (\f -> f >= 0 && f < 1)
                        |> Expect.equal True
            ]
        , describe "plants"
            [ test "stages follow cumulative points" <|
                \_ ->
                    case List.head (fresh 1).content.plants of
                        Just p ->
                            List.map (Plants.stage p) [ 0, 2, 5, 10, 15 ]
                                |> Expect.equal [ Seed, Sprout, Growing, Mature, Ready ]

                        Nothing ->
                            Expect.fail "no plants"
            , test "a greenhouse grows faster than the open bed, within its limits" <|
                \_ ->
                    let
                        s =
                            fresh 1

                        season =
                            Step.currentSeason s

                        ps =
                            { plant = "potato", points = 0, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }
                    in
                    Expect.all
                        [ \_ -> Plants.weeklyGrowth s.content.rules (Bed 0) False season ps |> Expect.within (Expect.Absolute 0.0001) 0.4
                        , \_ -> Plants.weeklyGrowth s.content.rules Greenhouse False season ps |> Expect.within (Expect.Absolute 0.0001) 0.7
                        ]
                        ()
            , test "a windowsill plant stops at Growing" <|
                \_ ->
                    case List.head (fresh 6).content.plants of
                        Just p ->
                            Plants.pointCap Windowsill p
                                |> (\cap -> Plants.stage p cap)
                                |> Expect.equal Growing

                        Nothing ->
                            Expect.fail "no plants"
            ]
        , describe "sowing"
            [ test "a crop sown in its season is not out of season" <|
                \_ ->
                    case slotAt 0 (fresh 6 |> sow 0 "potato") of
                        Occupied ps ->
                            Expect.equal False ps.outOfSeason

                        _ ->
                            Expect.fail "nothing was sown"
            , test "sowing in late autumn is out of season for potatoes" <|
                \_ ->
                    case slotAt 0 (fresh 1 |> sow 0 "potato") of
                        Occupied ps ->
                            Expect.equal True ps.outOfSeason

                        _ ->
                            Expect.fail "nothing was sown"
            , test "sowing only fills an empty slot" <|
                \_ ->
                    let
                        s =
                            fresh 6 |> sow 0 "potato"
                    in
                    sow 0 "lettuce" s |> slotAt 0 |> Expect.equal (slotAt 0 s)
            , test "tapping an empty slot with the Seeds tool does not sow" <|
                \_ ->
                    tap 0 (fresh 6) |> slotAt 0 |> Expect.equal Empty
            ]
        , describe "growth"
            [ test "a potato grows from seed to harvest" <|
                \_ ->
                    let
                        -- 15 points at growth 1.0: Ready after 15 weeks; meter 50 + 1 sprout + 4 + 2 first harvest
                        grown =
                            fresh 6 |> sow 0 "potato" |> weeks 15 |> Tuple.first

                        harvested =
                            grown |> withTool Hands |> tap 0
                    in
                    Expect.all
                        [ \_ -> Expect.equal Empty (slotAt 0 harvested)
                        , \_ -> Expect.equal (Just 1) (Dict.get "potato" harvested.harvests)
                        , \_ -> Expect.equal 57 harvested.meter
                        ]
                        ()
            , test "a thirsty plant droops, then dies the week after" <|
                \_ ->
                    let
                        dry =
                            fresh 6 |> sow 0 "potato" |> (\s -> { s | places = List.map (\p -> { p | moisture = 0 }) s.places })

                        ( afterOne, ev1 ) =
                            weeks 1 dry

                        ( afterTwo, ev2 ) =
                            weeks 1 afterOne
                    in
                    Expect.all
                        [ \_ -> Expect.equal True (List.any (\e -> e == PlantDrooped 0 "potato") ev1)
                        , \_ -> Expect.equal True (List.any (\e -> e == PlantDied 0 "potato" Thirst) ev2)
                        , \_ -> Expect.equal (Dead "potato") (slotAt 0 afterTwo)
                        ]
                        ()
            , test "a Ready crop goes over after 3 weeks" <|
                \_ ->
                    let
                        ( s, _ ) =
                            fresh 6 |> sow 0 "potato" |> weeks 19
                    in
                    Expect.equal (Dead "potato") (slotAt 0 s)
            , test "a cut-and-come-again crop is picked again, then cleared" <|
                \_ ->
                    let
                        -- lettuce: 7 points to Ready, then 2 points per regrowth, 2 regrowths
                        firstPick =
                            fresh 6 |> sow 0 "lettuce" |> weeks 7 |> Tuple.first |> withTool Hands |> tap 0

                        regrowing =
                            case slotAt 0 firstPick of
                                Occupied ps ->
                                    ( ps.regrowsLeft, ps.points )

                                _ ->
                                    ( -1, -1 )

                        -- the second pick uses up the last regrowth; the next pick clears the slot
                        secondPick =
                            firstPick |> weeks 2 |> Tuple.first |> tap 0

                        thirdPick =
                            secondPick |> weeks 2 |> Tuple.first |> tap 0

                        leftAfterSecond =
                            case slotAt 0 secondPick of
                                Occupied ps ->
                                    ps.regrowsLeft

                                _ ->
                                    -1
                    in
                    Expect.all
                        [ \_ -> Expect.equal ( 1, 5 ) regrowing
                        , \_ -> Expect.equal 2 (Dict.get "lettuce" secondPick.harvests |> Maybe.withDefault 0)
                        , \_ -> Expect.equal 0 leftAfterSecond
                        , \_ -> Expect.equal Empty (slotAt 0 thirdPick)
                        ]
                        ()
            , test "the year ends at week 51" <|
                \_ ->
                    let
                        ( s, evs ) =
                            weeks 60 (fresh 1)
                    in
                    Expect.all
                        [ \_ -> Expect.equal 51 s.week
                        , \_ -> Expect.equal True s.finished
                        , \_ -> Expect.equal 1 (List.length (List.filter ((==) YearEnded) evs))
                        ]
                        ()
            , test "a whole year runs with every slot sown" <|
                \_ ->
                    let
                        full =
                            List.foldl (\i st -> sow i "potato" st) (fresh 6) (List.range 0 (Garden.slotCount - 1))

                        ( s, evs ) =
                            weeks 60 full
                    in
                    Expect.all
                        [ \_ -> Expect.equal True s.finished
                        , \_ -> Expect.equal 1 (List.length (List.filter ((==) YearEnded) evs))
                        ]
                        ()
            ]
        , describe "places"
            [ test "the greenhouse shares one moisture value and caps at 3 when watered" <|
                \_ ->
                    let
                        s =
                            fresh 6 |> withTool Can |> tap 15 |> tap 18 |> tap 16
                    in
                    Expect.all
                        [ \_ -> moistureOf Greenhouse s |> Expect.equal 3
                        , \_ -> moistureOf (Bed 0) s |> Expect.equal 2
                        ]
                        ()
            , test "the greenhouse dries each week in the growing months, the outdoor beds only in summer" <|
                \_ ->
                    let
                        ( s, _ ) =
                            weeks 1 (fresh 6)
                    in
                    Expect.all
                        [ \_ -> moistureOf Greenhouse s |> Expect.equal 1
                        , \_ -> moistureOf (Bed 0) s |> Expect.equal 2
                        ]
                        ()
            , test "a windowsill plant stays at Growing however long it lives" <|
                \_ ->
                    let
                        -- a potato already near Growing's end, on a windowsill that is kept moist
                        near =
                            fresh 6
                                |> sow 19 "potato"
                                |> (\s -> { s | slots = List.indexedMap (\i sl -> if i == 19 then Occupied { plant = "potato", points = 9.9, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False } else sl) s.slots })
                                |> (\s -> { s | places = List.indexedMap (\j p -> if j == 6 then { p | moisture = 4 } else p) s.places })

                        ( after, _ ) =
                            weeks 1 near
                    in
                    case ( Content.plantById "potato" after.content, slotAt 19 after ) of
                        ( Just plant, Occupied ps ) ->
                            Expect.all
                                [ \_ -> Plants.stage plant ps.points |> Expect.equal Growing
                                , \_ -> Expect.atMost 9.999 ps.points
                                ]
                                ()

                        _ ->
                            Expect.fail "the windowsill plant was lost"
            ]
        , describe "meter"
            [ test "never drops below the floor" <|
                \_ ->
                    Meter.change -100 (setMeter 12 (fresh 1))
                        |> Tuple.first
                        |> .meter
                        |> Expect.equal 10
            , test "drops by at most 10 in a week" <|
                \_ ->
                    Meter.change -50 (fresh 1) |> Tuple.second |> Expect.equal -10
            , test "the weekly drop allowance resets each week" <|
                \_ ->
                    let
                        s =
                            Meter.change -50 (fresh 1) |> Tuple.first

                        next =
                            Step.step { s | tick = 3 } |> Tuple.first
                    in
                    Expect.equal 0 next.meterDrop
            ]
        , describe "save"
            [ test "round-trips the whole state" <|
                \_ ->
                    let
                        s =
                            fresh 6 |> sow 0 "potato" |> sow 15 "lettuce" |> weeks 3 |> Tuple.first
                    in
                    Save.decode s.content (Save.encode s) |> Expect.equal (Ok s)
            , test "upgrades a version 1 save: one moisture value becomes one per place" <|
                \_ ->
                    let
                        v1 =
                            """{"version":1,"week":6,"tick":0,"rng":5,"meter":50,"meterDrop":0,"moisture":3,
                               "slots":[{"kind":"plant","plant":"potato","points":2,"drooped":false,"readyWeeks":0,"outOfSeason":false}],
                               "tool":"seeds","harvests":{},"finished":false}"""
                    in
                    case Save.decode (fresh 1).content v1 of
                        Ok s ->
                            Expect.all
                                [ \_ -> List.map .moisture s.places |> Expect.equal (List.repeat Garden.placeCount 3)
                                , \_ -> List.length s.slots |> Expect.equal Garden.slotCount
                                , \_ ->
                                    slotAt 0 s
                                        |> Expect.equal (Occupied { plant = "potato", points = 2, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False })
                                ]
                                ()

                        Err e ->
                            Expect.fail (Debug.toString e)
            , test "rejects an unknown version" <|
                \_ ->
                    case Save.decode (fresh 1).content "{\"version\":99}" of
                        Err _ ->
                            Expect.pass

                        Ok _ ->
                            Expect.fail "should not decode"
            ]
        ]

