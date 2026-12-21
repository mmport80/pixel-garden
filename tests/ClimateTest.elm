module ClimateTest exposing (suite)

{-| Weather and what it does to the garden. Each test forces the weather it
needs, so the outcome doesn't depend on the random numbers.
-}

import Content exposing (Rules, Weights)
import Dict
import Expect
import Fixtures exposing (fresh)
import Sim.Garden as Garden exposing (Place(..))
import Sim.Save as Save
import Sim.State exposing (..)
import Sim.Step as Step
import Sim.Weather as Weather exposing (Weather(..))
import Test exposing (Test, describe, test)


{-| Run n ticks, collecting events. Four ticks is a week in the fixtures.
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


weeks : Int -> GameState -> ( GameState, List GameEvent )
weeks n =
    ticks (4 * n)


act : Action -> GameState -> GameState
act a s =
    Step.apply a s |> Tuple.first


sow : Int -> String -> GameState -> GameState
sow i plantId =
    act (Sow i plantId)


tapWith : Tool -> Int -> GameState -> GameState
tapWith tool i s =
    s |> act (SelectTool tool) |> act (TapSlot i)


{-| Every season rolls this weather from now on.
-}
allWeather : Weights -> GameState -> GameState
allWeather w s =
    let
        c =
            s.content
    in
    { s | content = { c | weather = Dict.map (\_ _ -> w) c.weather } }


{-| The weather for the coming week only.
-}
nextWeek : Weather -> GameState -> GameState
nextWeek w s =
    { s | forecast = w }


withRules : (Rules -> Rules) -> GameState -> GameState
withRules f s =
    let
        c =
            s.content
    in
    { s | content = { c | rules = f c.rules } }


{-| Put a plant at `i` with the given points, and nothing else changed.
-}
placeGrown : Int -> String -> Float -> GameState -> GameState
placeGrown i plantId points s =
    let
        ps =
            { plant = plantId, points = points, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }
    in
    { s | slots = List.indexedMap (\j sl -> ifIndex j i (Occupied ps) sl) s.slots }


ifIndex : Int -> Int -> a -> a -> a
ifIndex j target yes no =
    if j == target then
        yes

    else
        no


onlyFrost : Weights
onlyFrost =
    { sunny = 0, drizzle = 0, heavy = 0, frost = 100, gale = 0, snow = 0 }


onlyGale : Weights
onlyGale =
    { sunny = 0, drizzle = 0, heavy = 0, frost = 0, gale = 100, snow = 0 }


onlyDrizzle : Weights
onlyDrizzle =
    { sunny = 0, drizzle = 100, heavy = 0, frost = 0, gale = 0, snow = 0 }


onlyHeavy : Weights
onlyHeavy =
    { sunny = 0, drizzle = 0, heavy = 100, frost = 0, gale = 0, snow = 0 }


onlySunny : Weights
onlySunny =
    { sunny = 100, drizzle = 0, heavy = 0, frost = 0, gale = 0, snow = 0 }


placeOf : Place -> GameState -> PlaceState
placeOf place s =
    Step.placeAt place s


slotHead : Int -> GameState -> Maybe Slot
slotHead i s =
    List.drop i s.slots |> List.head


hasEvent : GameEvent -> List GameEvent -> Bool
hasEvent e evs =
    List.any ((==) e) evs


isFlattened : GameEvent -> Bool
isFlattened e =
    case e of
        PlantFlattened _ _ ->
            True

        _ ->
            False


suite : Test
suite =
    describe "climate"
        [ describe "weather rolls"
            [ test "frost never comes after the last frost week" <|
                \_ ->
                    let
                        s =
                            allWeather onlyFrost (fresh 6)
                    in
                    Weather.roll s.content (s.content.rules.lastFrostWeek + 1) [] 99
                        |> Tuple.first
                        |> Expect.notEqual Frost
            , test "there is no gale in Show week" <|
                \_ ->
                    let
                        s =
                            allWeather onlyGale (fresh 6)
                    in
                    Weather.roll s.content s.content.rules.noGaleWeek [] 99
                        |> Tuple.first
                        |> Expect.notEqual Gale
            , test "never three frosts in a row" <|
                \_ ->
                    let
                        s =
                            allWeather onlyFrost (fresh 6)
                    in
                    Weather.roll s.content 10 [ Frost, Frost ] 99
                        |> Tuple.first
                        |> Expect.notEqual Frost
            , test "this week's weather is last week's forecast" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6 |> nextWeek Gale |> weeks 1
                    in
                    after.weather |> Expect.equal Gale
            ]
        , describe "frost"
            [ test "frost kills a tender crop in an open bed" <|
                \_ ->
                    let
                        ( after, evs ) =
                            fresh 6
                                |> sow 0 "courgette"
                                |> nextWeek Frost
                                |> weeks 1
                    in
                    Expect.all
                        [ \_ -> slotHead 0 after |> Expect.equal (Just (Dead "courgette"))
                        , \_ -> Expect.equal True (hasEvent (PlantDied 0 "courgette" Frosted) evs)
                        ]
                        ()
            , test "fleece protects a bed from frost" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6
                                |> sow 0 "courgette"
                                |> tapWith Fleece 0
                                |> nextWeek Frost
                                |> weeks 1
                    in
                    case slotHead 0 after of
                        Just (Occupied ps) ->
                            Expect.equal "courgette" ps.plant

                        _ ->
                            Expect.fail "the courgette was lost under fleece"
            , test "the greenhouse never frosts" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6
                                |> sow 15 "courgette"
                                |> nextWeek Frost
                                |> weeks 1
                    in
                    case slotHead 15 after of
                        Just (Occupied ps) ->
                            Expect.equal "courgette" ps.plant

                        _ ->
                            Expect.fail "the greenhouse courgette was lost"
            , test "the greenhouse doesn't dry out in the cold months" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 1
                                |> allWeather onlySunny
                                |> weeks 3
                    in
                    (placeOf Greenhouse after).moisture
                        |> Expect.equal (placeOf Greenhouse (fresh 1)).moisture
            , test "the greenhouse dries out in the growing months" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6
                                |> allWeather onlySunny
                                |> weeks 2
                    in
                    (placeOf Greenhouse after).moisture
                        |> Expect.lessThan (placeOf Greenhouse (fresh 6)).moisture
            , test "a grown hardy crop survives frost" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6
                                |> placeGrown 0 "potato" 6
                                |> nextWeek Frost
                                |> weeks 1
                    in
                    case slotHead 0 after of
                        Just (Occupied _) ->
                            Expect.pass

                        _ ->
                            Expect.fail "a Growing potato died of frost"
            ]
        , describe "wind"
            [ test "a gale flattens a tall crop at Mature, and the meter drops by 2" <|
                \_ ->
                    let
                        ( after, evs ) =
                            fresh 6
                                |> withRules (\r -> { r | flattenChance = 1.0 })
                                |> placeGrown 0 "sunflower" 14
                                |> nextWeek Gale
                                |> weeks 1
                    in
                    Expect.all
                        [ \_ -> Expect.equal True (hasEvent (PlantFlattened 0 "sunflower") evs)
                        , \_ -> Expect.equal True (hasEvent (MeterChanged -2) evs)
                        , \_ ->
                            case slotHead 0 after of
                                Just (Occupied ps) ->
                                    Expect.equal True ps.flattened

                                _ ->
                                    Expect.fail "the sunflower was lost"
                        ]
                        ()
            , test "a gale does not touch a short crop" <|
                \_ ->
                    let
                        ( _, evs ) =
                            fresh 6
                                |> withRules (\r -> { r | flattenChance = 1.0 })
                                |> sow 0 "lettuce"
                                |> nextWeek Gale
                                |> weeks 1
                    in
                    Expect.equal False (List.any isFlattened evs)
            ]
        , describe "rain and cover"
            [ test "heavy rain wets an open bed" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6 |> nextWeek HeavyRain |> weeks 1
                    in
                    (placeOf (Bed 0) after).moisture |> Expect.equal 4
            , test "fleece keeps the rain off" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 6 |> tapWith Fleece 0 |> nextWeek HeavyRain |> weeks 1

                        bed =
                            placeOf (Bed 0) after
                    in
                    Expect.all
                        [ \_ -> bed.covered |> Expect.equal True
                        , \_ -> bed.moisture |> Expect.equal 2
                        ]
                        ()
            , test "a sunny fortnight under fleece in summer dries the bed out" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 41
                                |> tapWith Fleece 0
                                |> allWeather onlySunny
                                |> weeks 2
                    in
                    (placeOf (Bed 0) after).moisture |> Expect.equal 0
            , test "fleece only goes on beds" <|
                \_ ->
                    (placeOf Greenhouse (fresh 6 |> tapWith Fleece 15)).covered
                        |> Expect.equal False
            ]
        , describe "waterlogging"
            [ test "two soggy weeks in a row rot a seedling that is not rot-proof" <|
                \_ ->
                    let
                        ( after, evs ) =
                            fresh 6
                                |> sow 0 "potato"
                                |> withRules (\r -> { r | rotChance = 1.0 })
                                |> allWeather onlyHeavy
                                |> weeks 4
                    in
                    Expect.all
                        [ \_ -> Expect.equal True (hasEvent (PlantDied 0 "potato" Rotted) evs)
                        , \_ -> slotHead 0 after |> Expect.equal (Just (Dead "potato"))
                        ]
                        ()
            , test "garlic does not mind the wet" <|
                \_ ->
                    let
                        ( after, _ ) =
                            fresh 1
                                |> sow 0 "garlic"
                                |> withRules (\r -> { r | rotChance = 1.0 })
                                |> allWeather onlyHeavy
                                |> weeks 4
                    in
                    case slotHead 0 after of
                        Just (Occupied _) ->
                            Expect.pass

                        _ ->
                            Expect.fail "the garlic rotted"
            ]
        , describe "blight"
            [ test "two rain weeks in summer bring mist, then blight, then the crop dies" <|
                \_ ->
                    let
                        -- wet from the start, so the potato never thirsts
                        s =
                            fresh 41
                                |> sow 0 "potato"
                                |> withRules (\r -> { r | blightChance = 1.0 })
                                |> allWeather onlyDrizzle
                                |> nextWeek Drizzle

                        ( afterMist, _ ) =
                            weeks 2 s

                        ( afterBlight, _ ) =
                            weeks 1 afterMist

                        ( afterDeath, evs ) =
                            weeks 1 afterBlight
                    in
                    Expect.all
                        [ \_ -> afterMist.mist |> Expect.equal True
                        , \_ ->
                            case slotHead 0 afterBlight of
                                Just (Occupied ps) ->
                                    Expect.equal True ps.blighted

                                _ ->
                                    Expect.fail "the potato was not blighted"
                        , \_ -> Expect.equal True (hasEvent (PlantDied 0 "potato" Blighted) evs)
                        , \_ -> slotHead 0 afterDeath |> Expect.equal (Just (Dead "potato"))
                        ]
                        ()
            , test "a blighted crop picked in time is worth half" <|
                \_ ->
                    let
                        s =
                            fresh 41
                                |> sow 0 "potato"
                                |> withRules (\r -> { r | blightChance = 1.0 })
                                |> allWeather onlyDrizzle
                                |> nextWeek Drizzle
                                |> weeks 3
                                |> Tuple.first
                                |> tapWith Hands 0
                    in
                    -- potato harvest meter is 4: half is 2, plus the 2 first-harvest bonus, on 50
                    Expect.equal 54 s.meter
            ]
        , describe "saves"
            [ test "a version 2 save gets a moisture value per place" <|
                \_ ->
                    let
                        empties =
                            String.join "," (List.repeat 22 "{\"kind\":\"empty\"}")

                        v2 =
                            "{\"version\":2,\"week\":6,\"tick\":0,\"rng\":5,\"meter\":50,\"meterDrop\":0,\"moisture\":[3,3,3,3,3,3,3],\"slots\":[" ++ empties ++ "],\"tool\":\"seeds\",\"harvests\":{},\"finished\":false}"
                    in
                    case Save.decode (fresh 1).content v2 of
                        Ok s ->
                            List.map .moisture s.places |> Expect.equal (List.repeat Garden.placeCount 3)

                        Err e ->
                            Expect.fail (Debug.toString e)
            ]
        ]
