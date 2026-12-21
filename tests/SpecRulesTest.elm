module SpecRulesTest exposing (suite)

{-| Rules from docs/01-game-mechanics.md that a review found missing or off:
the birthday weather, who the frost and gale warnings are for, warnings that
come back, jobs on blighted plants, earthing up on the last-frost week, and
dates after the year's end.
-}

import Content exposing (Content)
import Dict
import Expect
import Fixtures exposing (content, fresh)
import Sim.Calendar as Calendar
import Sim.Jobs as Jobs
import Sim.Life as Life
import Sim.Rng as Rng
import Sim.State exposing (..)
import Sim.Weather as Weather exposing (Weather(..))
import Test exposing (Test, describe, test)


plantIn : Int -> String -> Float -> GameState -> GameState
plantIn slot id points s =
    let
        ps =
            { plant = id, points = points, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }
    in
    { s | slots = List.indexedMap (\i sl -> if i == slot then Occupied ps else sl) s.slots }


withForecast : Weather -> GameState -> GameState
withForecast w s =
    { s | forecast = w }


{-| Summer that is nearly all heavy rain, with a sliver of sun.
-}
wetSummer : Content
wetSummer =
    { content | weather = Dict.insert "summer" { sunny = 1, drizzle = 0, heavy = 99, frost = 0, gale = 0, snow = 0 } content.weather }


rollMany : Int -> List Weather
rollMany week =
    List.map (\seed -> Weather.roll wetSummer week [] (Rng.fromSeed seed) |> Tuple.first) (List.range 1 40)


suite : Test
suite =
    describe "spec rules"
        [ describe "the birthday weather"
            [ test "the last week is always dry and still" <|
                \_ ->
                    rollMany 51 |> List.all ((==) Sunny) |> Expect.equal True
            , test "the week before can still rain" <|
                \_ ->
                    rollMany 50 |> List.member HeavyRain |> Expect.equal True
            ]
        , describe "warnings"
            [ test "frost is a warning for a hardy seedling too" <|
                \_ ->
                    fresh 10
                        |> plantIn 0 "potato" 0
                        |> withForecast Frost
                        |> Life.topHint
                        |> Maybe.map .id
                        |> Expect.equal (Just "frost")
            , test "snow counts as frost" <|
                \_ ->
                    fresh 10
                        |> plantIn 0 "potato" 0
                        |> withForecast Snow
                        |> Life.topHint
                        |> Maybe.map .id
                        |> Expect.equal (Just "frost")
            , test "a grown hardy plant needs no frost warning" <|
                \_ ->
                    fresh 10
                        |> plantIn 0 "potato" 7
                        |> withForecast Frost
                        |> Life.topHint
                        |> Expect.equal Nothing
            , test "a gale warning for a mature sunflower" <|
                \_ ->
                    fresh 41
                        |> plantIn 0 "sunflower" 14
                        |> withForecast Gale
                        |> Life.topHint
                        |> Maybe.map .id
                        |> Expect.equal (Just "gale")
            , test "no gale warning once it is tied in" <|
                \_ ->
                    let
                        s =
                            fresh 41 |> plantIn 0 "sunflower" 14 |> withForecast Gale

                        tied =
                            { s | slots = List.map (\sl -> case sl of
                                Occupied ps -> Occupied { ps | jobDone = True }
                                other -> other) s.slots }
                    in
                    Life.topHint tied |> Expect.equal Nothing
            , test "a warning comes back the next time it is true" <|
                \_ ->
                    let
                        s =
                            fresh 10 |> plantIn 0 "potato" 0 |> withForecast Frost
                    in
                    Life.topHint { s | hintsSeen = [ "frost" ] }
                        |> Maybe.map .id
                        |> Expect.equal (Just "frost")
            ]
        , describe "jobs"
            [ test "a blighted plant is lifted, not tended" <|
                \_ ->
                    let
                        s =
                            fresh 40 |> plantIn 0 "potato" 7

                        blighted =
                            { s | slots = List.map (\sl -> case sl of
                                Occupied ps -> Occupied { ps | blighted = True }
                                other -> other) s.slots }
                    in
                    case List.head blighted.slots of
                        Just (Occupied ps) ->
                            Jobs.available blighted ps |> Expect.equal False

                        _ ->
                            Expect.fail "no potato"
            , test "earthing up opens on the last-frost week, when the story asks for it" <|
                \_ ->
                    let
                        s =
                            fresh 30 |> plantIn 0 "potato" 7
                    in
                    case List.head s.slots of
                        Just (Occupied ps) ->
                            Jobs.available s ps |> Expect.equal True

                        _ ->
                            Expect.fail "no potato"
            ]
        , describe "dates after the year's end"
            [ test "week 1 is 1 November" <|
                \_ -> Calendar.dateLabel 1 |> Expect.equal "1 November"
            , test "week 53 is 31 October" <|
                \_ -> Calendar.dateLabel 53 |> Expect.equal "31 October"
            , test "week 54 carries on into November" <|
                \_ -> Calendar.dateLabel 54 |> Expect.equal "7 November"
            ]
        ]
