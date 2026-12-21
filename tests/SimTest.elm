module SimTest exposing (suite)

import Dict
import Expect
import Fixtures exposing (fresh)
import Sim.Calendar as Calendar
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


tap : Int -> GameState -> GameState
tap i s =
    Step.apply (TapSlot i) s |> Tuple.first


withTool : Tool -> GameState -> GameState
withTool t s =
    { s | tool = t }


setMeter : Int -> GameState -> GameState
setMeter m s =
    { s | meter = m }


{-| 4 ticks per week in the fixtures.
-}
weeks : Int -> GameState -> ( GameState, List GameEvent )
weeks n =
    ticks (4 * n)


suite : Test
suite =
    describe "simulation"
        [ describe "calendar"
            [ test "week 1 is 1 November" <|
                \_ -> Calendar.dateLabel 1 |> Expect.equal "1 November"
            , test "week 20 starts on 14 March" <|
                \_ -> Calendar.dateLabel 20 |> Expect.equal "14 March"
            , test "week 51 is 17 October" <|
                \_ -> Calendar.dateLabel 51 |> Expect.equal "17 October"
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
            ]
        , describe "step"
            [ test "a week passes after ticksPerWeek ticks" <|
                \_ -> ticks 4 (fresh 1) |> Tuple.first |> .week |> Expect.equal 2
            , test "sowing uses the Seeds tool on an empty slot" <|
                \_ ->
                    case (tap 0 (fresh 6)).slots of
                        (Occupied ps) :: _ ->
                            Expect.equal False ps.outOfSeason

                        _ ->
                            Expect.fail "nothing was sown"
            , test "sowing in late autumn is out of season" <|
                \_ ->
                    case (tap 0 (fresh 1)).slots of
                        (Occupied ps) :: _ ->
                            Expect.equal True ps.outOfSeason

                        _ ->
                            Expect.fail "nothing was sown"
            , test "a potato grows from seed to harvest" <|
                \_ ->
                    let
                        -- 15 points at growth 1.0: Ready after 15 weeks; meter 50 + 1 sprout + 4 + 2 first harvest
                        grown =
                            fresh 6 |> tap 0 |> weeks 15 |> Tuple.first

                        harvested =
                            grown |> withTool Hands |> tap 0
                    in
                    Expect.all
                        [ \_ -> Expect.equal Empty (List.head harvested.slots |> Maybe.withDefault (Dead ""))
                        , \_ -> Expect.equal (Just 1) (Dict.get "potato" harvested.harvests)
                        , \_ -> Expect.equal 57 harvested.meter
                        ]
                        ()
            , test "a thirsty plant droops, then dies the week after" <|
                \_ ->
                    let
                        dry =
                            fresh 6 |> tap 0 |> (\s -> { s | moisture = 0 })

                        ( afterOne, ev1 ) =
                            weeks 1 dry

                        ( afterTwo, ev2 ) =
                            weeks 1 afterOne
                    in
                    Expect.all
                        [ \_ -> Expect.equal True (List.any (\e -> e == PlantDrooped 0 "potato") ev1)
                        , \_ -> Expect.equal True (List.any (\e -> e == PlantDied 0 "potato" Thirst) ev2)
                        , \_ -> Expect.equal (Dead "potato") (List.head afterTwo.slots |> Maybe.withDefault Empty)
                        ]
                        ()
            , test "a Ready crop goes over after 3 weeks" <|
                \_ ->
                    let
                        ( s, evs ) =
                            fresh 6 |> tap 0 |> weeks 19
                    in
                    Expect.equal True (List.any (\e -> e == PlantDied 0 "potato" GoneOver) evs || List.head s.slots == Just (Dead "potato"))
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
            ]
        , describe "meter"
            [ test "never drops below the floor" <|
                \_ ->
                    Meter.change -100 (setMeter 12 (fresh 1))
                        |> Tuple.first |> .meter |> Expect.equal 10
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
                            fresh 6 |> tap 0 |> weeks 3 |> Tuple.first
                    in
                    Save.decode s.content (Save.encode s) |> Expect.equal (Ok s)
            , test "rejects an unknown version" <|
                \_ ->
                    case Save.decode (fresh 1).content "{\"version\":99}" of
                        Err _ ->
                            Expect.pass

                        Ok _ ->
                            Expect.fail "should not decode"
            ]
        ]
