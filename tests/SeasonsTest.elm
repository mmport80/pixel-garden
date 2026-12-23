module SeasonsTest exposing (suite)

{-| Plants keep real Irish timing, with the real content files: bulbs flower by the
calendar, and a gardener who does the water jobs never sees a plant droop.
-}

import Content exposing (Content)
import Expect
import Json.Decode as D
import RealContent
import Sim.Plants as Plants
import Sim.State as State exposing (..)
import Sim.Step as Step
import Sim.Weather exposing (Weather(..))
import Test exposing (Test, describe, test)


real : Content
real =
    case D.decodeString Content.decoder RealContent.json of
        Ok c ->
            c

        Err e ->
            Debug.todo (D.errorToString e)


plantAt : Int -> String -> Float -> GameState -> GameState
plantAt i id points s =
    let
        ps =
            { plant = id, points = points, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }
    in
    { s | slots = List.indexedMap (\j sl -> if j == i then Occupied ps else sl) s.slots }


stageAt : Int -> GameState -> Maybe Stage
stageAt i s =
    case List.drop i s.slots |> List.head of
        Just (Occupied ps) ->
            Content.plantById ps.plant s.content |> Maybe.map (\pl -> Plants.stage pl ps.points)

        _ ->
            Nothing


endWeek : GameState -> ( GameState, List GameEvent )
endWeek =
    Step.apply EndWeek


drooped : List GameEvent -> Bool
drooped =
    List.any
        (\e ->
            case e of
                PlantDrooped _ _ ->
                    True

                _ ->
                    False
        )


suite : Test
suite =
    describe "seasons"
        [ test "tulips planted late and grown slowly still flower in mid-April" <|
            \_ ->
                State.new real 1 23
                    |> plantAt 0 "tulip" 3
                    |> endWeek
                    |> Tuple.first
                    |> stageAt 0
                    |> Expect.equal (Just Ready)
        , test "a watered greenhouse comes through a sunny summer week" <|
            \_ ->
                State.new real 1 34
                    |> plantAt 15 "chilli" 12
                    |> (\s -> { s | forecast = Sunny })
                    |> Step.apply (Tend 15)
                    |> Tuple.first
                    |> endWeek
                    |> Tuple.second
                    |> drooped
                    |> Expect.equal False
        , test "the water job comes before a drying week, not after" <|
            \_ ->
                State.new real 1 34
                    |> plantAt 15 "chilli" 12
                    |> (\s -> { s | forecast = Sunny, places = List.indexedMap (\j p -> if j == 5 then { p | moisture = 3 } else p) s.places })
                    |> (\s -> Step.nextJob s 15)
                    |> Expect.equal (Just WaterJob)
        ]
