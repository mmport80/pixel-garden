module CoreLoopTest exposing (suite)

{-| The second-pass loop (docs/04-core-loop.md): weeks are turns, jobs cost daylight,
and a tap does the job the slot needs most.
-}

import Content exposing (Request)
import Expect
import Fixtures exposing (fresh)
import Sim.Garden as Garden exposing (Place(..))
import Sim.State exposing (..)
import Sim.Step as Step
import Sim.Weather
import Test exposing (Test, describe, test)


apply : Action -> GameState -> GameState
apply a s =
    Step.apply a s |> Tuple.first


events : Action -> GameState -> List GameEvent
events a s =
    Step.apply a s |> Tuple.second


plantAt : Int -> (PlantState -> PlantState) -> String -> GameState -> GameState
plantAt i f id s =
    { s
        | slots =
            List.indexedMap
                (\j slot ->
                    if j == i then
                        Occupied (f { plant = id, points = 3, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False })

                    else
                        slot
                )
                s.slots
    }


moisture : Place -> Int -> GameState -> GameState
moisture place m s =
    { s
        | places =
            List.indexedMap
                (\j p ->
                    if j == Garden.placeIndex place then
                        { p | moisture = m }

                    else
                        p
                )
                s.places
    }


sunflowerAsk : Request
sunflowerAsk =
    { id = "t_sunflower", who = "son", speaker = "T", week = 7, by = 30, ask = "A sunflower?", note = "Sunflower", plant = "sunflower", stage = "Mature", harvests = 0, meter = 4, thanks = "Tall!" }


withRequests : List Request -> GameState -> GameState
withRequests rs s =
    let
        c =
            s.content
    in
    { s | content = { c | requests = rs } }


suite : Test
suite =
    describe "core loop"
        [ test "a request is asked in its week" <|
            \_ ->
                let
                    ( s, evs ) =
                        fresh 6 |> withRequests [ sunflowerAsk ] |> Step.apply EndWeek
                in
                Expect.all
                    [ \_ -> List.member (RequestAsked "t_sunflower") evs |> Expect.equal True
                    , \_ -> s.requestsOpen |> Expect.equal [ "t_sunflower" ]
                    ]
                    ()
        , test "a request for a grown plant is met when one reaches the stage" <|
            \_ ->
                let
                    s =
                        fresh 8
                            |> withRequests [ sunflowerAsk ]
                            |> (\st -> { st | requestsOpen = [ "t_sunflower" ] })
                            |> plantAt 0 (\p -> { p | points = 13.5 }) "sunflower"
                            |> moisture (Bed 0) 3

                    ( after, evs ) =
                        Step.apply EndWeek s
                in
                Expect.all
                    [ \_ -> List.member (RequestMet "t_sunflower") evs |> Expect.equal True
                    , \_ -> after.requestsMet |> Expect.equal [ "t_sunflower" ]
                    , \_ -> after.requestsOpen |> Expect.equal []
                    ]
                    ()
        , test "a request for a harvest is thanked as soon as she picks it" <|
            \_ ->
                let
                    ask =
                        { sunflowerAsk | id = "e_potato", plant = "potato", harvests = 1 }

                    s =
                        fresh 8
                            |> withRequests [ ask ]
                            |> (\st -> { st | requestsOpen = [ "e_potato" ] })
                            |> plantAt 0 (\p -> { p | points = 15 }) "potato"
                in
                Step.apply (Tend 0) s |> Tuple.second |> List.member (RequestMet "e_potato") |> Expect.equal True
        , test "a request past its week goes quietly" <|
            \_ ->
                fresh 30
                    |> withRequests [ sunflowerAsk ]
                    |> (\st -> { st | requestsOpen = [ "t_sunflower" ] })
                    |> apply EndWeek
                    |> .requestsOpen
                    |> Expect.equal []
        , test "a week starts with the season's daylight" <|
            \_ -> (fresh 6).daylight |> Expect.equal 5
        , test "a tap on a dry plant waters it, for an hour of daylight" <|
            \_ ->
                let
                    s =
                        fresh 6 |> plantAt 0 identity "potato" |> moisture (Bed 0) 0

                    after =
                        apply (Tend 0) s
                in
                Expect.all
                    [ \_ -> Step.nextJob s 0 |> Expect.equal (Just WaterJob)
                    , \_ -> after.daylight |> Expect.equal 4
                    , \_ -> Step.moistureAt (Bed 0) after |> Expect.atLeast 2
                    ]
                    ()
        , test "slugs come before weeds, and weeds before water" <|
            \_ ->
                let
                    s =
                        fresh 6 |> plantAt 0 (\p -> { p | weeds = True, slugs = True }) "potato" |> moisture (Bed 0) 0

                    afterSlugs =
                        apply (Tend 0) s
                in
                Expect.all
                    [ \_ -> Step.nextJob s 0 |> Expect.equal (Just SlugJob)
                    , \_ -> Step.nextJob afterSlugs 0 |> Expect.equal (Just WeedJob)
                    , \_ -> Step.nextJob (apply (Tend 0) afterSlugs) 0 |> Expect.equal (Just WaterJob)
                    ]
                    ()
        , test "slugs leave seeds in the ground alone, even on a wet week" <|
            \_ ->
                let
                    content =
                        (fresh 6).content

                    rules =
                        content.rules

                    s =
                        fresh 6
                            |> plantAt 0 (\p -> { p | points = 0 }) "potato"
                            |> (\st -> { st | content = { content | rules = { rules | slugChance = 1 } }, weather = Sim.Weather.HeavyRain, forecast = Sim.Weather.HeavyRain })
                in
                Step.apply EndWeek s
                    |> Tuple.first
                    |> .slots
                    |> List.head
                    |> Maybe.map
                        (\slot ->
                            case slot of
                                Occupied ps ->
                                    ps.slugs

                                _ ->
                                    True
                        )
                    |> Expect.equal (Just False)
        , test "with no daylight left a tap does nothing and says so" <|
            \_ ->
                let
                    s =
                        fresh 6 |> plantAt 0 identity "potato" |> moisture (Bed 0) 0 |> (\st -> { st | daylight = 0 })
                in
                events (Tend 0) s |> Expect.equal [ NoDaylight ]
        , test "a tap with nothing to do costs no daylight" <|
            \_ ->
                let
                    s =
                        fresh 6 |> plantAt 0 identity "potato" |> moisture (Bed 0) 3
                in
                Expect.all
                    [ \_ -> events (Tend 0) s |> Expect.equal [ NothingToDo 0 ]
                    , \_ -> (apply (Tend 0) s).daylight |> Expect.equal 5
                    ]
                    ()
        , test "sowing costs an hour of daylight" <|
            \_ -> (apply (Sow 0 "potato") (fresh 6)).daylight |> Expect.equal 4
        , test "an empty slot's job is sowing" <|
            \_ -> Step.nextJob (fresh 6) 0 |> Expect.equal (Just SowJob)
        , test "a dead plant is cleared first" <|
            \_ ->
                let
                    f =
                        fresh 6

                    s =
                        { f | slots = List.indexedMap (\j sl -> if j == 0 then Dead "potato" else sl) f.slots }
                in
                Step.nextJob s 0 |> Expect.equal (Just ClearJob)
        , test "next week starts a new week with fresh daylight" <|
            \_ ->
                let
                    s =
                        fresh 6 |> (\st -> { st | daylight = 0 }) |> apply EndWeek
                in
                Expect.all
                    [ \_ -> s.week |> Expect.equal 7
                    , \_ -> s.daylight |> Expect.equal 5
                    ]
                    ()
        , test "a weedy plant grows more slowly" <|
            \_ ->
                let
                    pointsAfter weedy =
                        fresh 6
                            |> plantAt 0 (\p -> { p | weeds = weedy }) "potato"
                            |> moisture (Bed 0) 3
                            |> apply EndWeek
                            |> .slots
                            |> List.head
                in
                case ( pointsAfter True, pointsAfter False ) of
                    ( Just (Occupied weedy), Just (Occupied clean) ) ->
                        Expect.lessThan clean.points weedy.points

                    _ ->
                        Expect.fail "the potato was lost"
        ]
