module LifeTest exposing (suite)

{-| Story beats, presents, cameos, hints, the Garden Show and saving them.
The fixtures have beats in weeks 2 and 5, a Show in week 43, and a cameo
for the son who always visits and a cat who never does.
-}

import Dict
import Expect
import Fixtures exposing (content, fresh)
import Sim.Garden as Garden
import Sim.Life as Life
import Sim.Save as Save
import Sim.Step as Step
import Sim.State exposing (..)
import Test exposing (Test, describe, test)


suite : Test
suite =
    describe "life"
        [ describe "story beats"
            [ test "a beat waits for its week" <|
                \_ ->
                    Life.beats (fresh 1)
                        |> Tuple.second
                        |> Expect.equal []
            , test "a beat plays once and gives its meter reward" <|
                \_ ->
                    let
                        c =
                            content

                        rewarding =
                            { c | story = [ { week = 2, caption = "Rewarded", meter = 2, lines = [], cue = "" } ] }

                        start =
                            fresh 2 |> (\st -> { st | content = rewarding })

                        ( s, evs ) =
                            Life.beats start
                    in
                    Expect.equal
                        ( [ BeatPlayed 2, MeterChanged 2 ], start.meter + 2, [ 2 ] )
                        ( evs, s.meter, s.beatsDone )
            , test "a second look at the same week plays nothing" <|
                \_ ->
                    let
                        ( once, _ ) =
                            Life.beats (fresh 5)
                    in
                    Life.beats once
                        |> Tuple.second
                        |> Expect.equal []
            ]
        , describe "presents"
            [ test "pots come at 70 on the meter, once" <|
                \_ ->
                    let
                        ( s, evs ) =
                            Life.afterWeek (fresh 10 |> (\st -> { st | meter = 72 }))

                        ( _, again ) =
                            Life.afterWeek s
                    in
                    Expect.all
                        [ \_ -> s.presents |> Expect.equal [ "pots" ]
                        , \_ -> evs |> List.filter isPresent |> List.length |> Expect.equal 1
                        , \_ -> again |> List.filter isPresent |> Expect.equal []
                        ]
                        ()
            , test "the gnome needs 85" <|
                \_ ->
                    let
                        ( s, _ ) =
                            Life.afterWeek (fresh 10 |> (\st -> { st | meter = 86 }))
                    in
                    Expect.all
                        [ \_ -> List.member "gnome" s.presents |> Expect.equal True
                        , \_ -> List.member "pots" s.presents |> Expect.equal True
                        ]
                        ()
            ]
        , describe "cameos"
            [ test "a line kept for summer is not said in November, and is said in May" <|
                \_ ->
                    let
                        summerOnly st =
                            { st
                                | content =
                                    { content
                                        | cameos =
                                            List.map
                                                (\c -> { c | lines = [ { text = "Sunflowers!", from = 27, to = 99 } ] })
                                                content.cameos
                                    }
                            }

                        said week =
                            Life.afterWeek (summerOnly (fresh week)) |> Tuple.second |> List.filter isCameo
                    in
                    Expect.all
                        [ \_ -> said 2 |> Expect.equal []
                        , \_ -> said 28 |> List.length |> Expect.equal 1
                        ]
                        ()
            , test "the son visits, and the cat never does" <|
                \_ ->
                    let
                        ( s, evs ) =
                            Life.afterWeek (fresh 10)
                    in
                    Expect.all
                        [ \_ -> s.lastCameo |> Expect.equal [ "son" ]
                        , \_ -> evs |> List.filter isCameo |> List.length |> Expect.equal 1
                        ]
                        ()
            , test "the son does not visit two weeks running" <|
                \_ ->
                    let
                        ( s1, _ ) =
                            Life.afterWeek (fresh 10)

                        ( s2, evs2 ) =
                            Life.afterWeek { s1 | week = 11 }
                    in
                    Expect.all
                        [ \_ -> evs2 |> List.filter isCameo |> Expect.equal []
                        , \_ -> s2.lastCameo |> Expect.equal []
                        ]
                        ()
            ]
        , describe "hints"
            [ test "a drooping plant gets the parched hint, and it stays while the plant droops" <|
                \_ ->
                    let
                        s =
                            withDrooped (fresh 10)

                        ( s2, evs ) =
                            Life.afterWeek s
                    in
                    Expect.all
                        [ \_ -> evs |> List.filter isHint |> Expect.equal [ HintGiven "Parched." ]
                        , \_ -> Life.topHint s2 |> Maybe.map .id |> Expect.equal (Just "parched")
                        ]
                        ()
            , test "with no warning to give, there is no warning" <|
                \_ ->
                    Life.topHint (fresh 10)
                        |> Expect.equal Nothing
            , test "the hint button always has something helpful to say, every week of the year" <|
                \_ ->
                    List.range 0 50
                        |> List.filter (\w -> Step.helpfulHint (fresh w) == Nothing)
                        |> Expect.equal []
            , test "a warning still comes first" <|
                \_ ->
                    Step.helpfulHint (withDrooped (fresh 10))
                        |> Expect.equal (Just "Parched.")
            , test "without a warning, the hint names the job and the crop" <|
                \_ ->
                    let
                        s =
                            withDrooped (fresh 10)

                        slugged =
                            { s
                                | slots =
                                    List.map
                                        (\slot ->
                                            case slot of
                                                Occupied ps ->
                                                    Occupied { ps | drooped = False, slugs = True }

                                                other ->
                                                    other
                                        )
                                        s.slots
                            }
                    in
                    Step.helpfulHint slugged
                        |> Maybe.map (String.startsWith "Slugs on the ")
                        |> Expect.equal (Just True)
            ]
        , describe "the Garden Show"
            [ test "a high score takes first prize" <|
                \_ ->
                    let
                        s =
                            (fresh 43 |> (\st -> { st | meter = 95, bestHarvest = Nothing }))
                    in
                    (Life.judge s).rosette.name
                        |> Expect.equal "First prize"
            , test "a chilli adds its bonus" <|
                \_ ->
                    let
                        s =
                            (fresh 43 |> (\st -> { st | meter = 80, bestHarvest = Just ( "chilli", 5 ) }))

                        j =
                            Life.judge s
                    in
                    Expect.all
                        [ \_ -> j.score |> Expect.equal 88
                        , \_ -> j.rosette.name |> Expect.equal "Second prize"
                        ]
                        ()
            , test "a low score is highly commended" <|
                \_ ->
                    let
                        s =
                            (fresh 43 |> (\st -> { st | meter = 40, bestHarvest = Nothing }))
                    in
                    (Life.judge s).rosette.name
                        |> Expect.equal "Highly commended"
            , test "the Show is judged on its week, once" <|
                \_ ->
                    let
                        ( s, evs ) =
                            Life.afterWeek (fresh 43 |> (\st -> { st | meter = 60 }))

                        ( _, again ) =
                            Life.afterWeek s
                    in
                    Expect.all
                        [ \_ -> s.rosette |> Expect.equal (Just "Third prize")
                        , \_ -> evs |> List.filter isShow |> List.length |> Expect.equal 1
                        , \_ -> again |> List.filter isShow |> Expect.equal []
                        ]
                        ()
            ]
        , describe "the ending and after"
            [ test "the year ends on its last week" <|
                \_ ->
                    let
                        ( s, _ ) =
                            Step.step (endingState False)
                    in
                    s.finished |> Expect.equal True
            , test "keeping pottering runs past the last week" <|
                \_ ->
                    let
                        ( s, _ ) =
                            Step.step (endingState True)
                    in
                    Expect.all
                        [ \_ -> s.finished |> Expect.equal False
                        , \_ -> s.week |> Expect.equal 51
                        ]
                        ()
            , test "Keep pottering clears the ending" <|
                \_ ->
                    let
                        ( s, _ ) =
                            Step.apply KeepPottering (fresh 51 |> (\st -> { st | finished = True }))
                    in
                    Expect.all
                        [ \_ -> s.finished |> Expect.equal False
                        , \_ -> s.pottering |> Expect.equal True
                        ]
                        ()
            ]
        , describe "the cake"
            [ test "no cake while the meter is under 70" <|
                \_ ->
                    let
                        cakes =
                            List.range 10 19
                                |> List.concatMap (\w -> Life.afterWeek (fresh w |> (\st -> { st | meter = 60 })) |> Tuple.second)
                    in
                    cakes |> List.filter (\e -> e == CakeOut) |> Expect.equal []
            ]
        , describe "saving"
            [ test "the story and Show state survive a save" <|
                \_ ->
                    let
                        s =
                            (fresh 10 |> (\st -> { st | beatsDone = [ 2, 5 ], presents = [ "pots" ], rosette = Just "Second prize", bestHarvest = Just ( "chilli", 4 ), lastCameo = [ "son" ], hintsSeen = [ "parched" ] }))
                    in
                    case Save.decode content (Save.encode s) of
                        Ok back ->
                            Expect.all
                                [ \_ -> back.beatsDone |> Expect.equal [ 2, 5 ]
                                , \_ -> back.presents |> Expect.equal [ "pots" ]
                                , \_ -> back.rosette |> Expect.equal (Just "Second prize")
                                , \_ -> back.bestHarvest |> Expect.equal (Just ( "chilli", 4 ))
                                , \_ -> back.lastCameo |> Expect.equal [ "son" ]
                                , \_ -> back.hintsSeen |> Expect.equal [ "parched" ]
                                ]
                                ()

                        Err e ->
                            Expect.fail (Debug.toString e)
            , test "a version 3 save gets its past beats marked as played" <|
                \_ ->
                    let
                        v3 =
                            Save.encode (fresh 3)
                                |> String.replace "\"version\":4" "\"version\":3"
                    in
                    case Save.decode content v3 of
                        Ok back ->
                            back.beatsDone |> Expect.equal [ 2 ]

                        Err e ->
                            Expect.fail (Debug.toString e)
            ]
        ]


withDrooped : GameState -> GameState
withDrooped s =
    let
        ps =
            { plant = "potato", points = 2, drooped = True, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }

        slots =
            List.indexedMap
                (\i slot ->
                    if i == 0 then
                        Occupied ps

                    else
                        slot
                )
                s.slots
    in
    { s | slots = slots }


isBeat : GameEvent -> Bool
isBeat e =
    case e of
        BeatPlayed _ ->
            True

        _ ->
            False


isPresent : GameEvent -> Bool
isPresent e =
    case e of
        PresentGiven _ ->
            True

        _ ->
            False


isCameo : GameEvent -> Bool
isCameo e =
    case e of
        CameoVisited _ _ ->
            True

        _ ->
            False


isHint : GameEvent -> Bool
isHint e =
    case e of
        HintGiven _ ->
            True

        _ ->
            False


isShow : GameEvent -> Bool
isShow e =
    case e of
        ShowJudged _ _ ->
            True

        _ ->
            False


{-| The last week of the year, one tick from the week's end, so one step ends it.
-}
endingState : Bool -> GameState
endingState pottering =
    let
        s =
            fresh 50
    in
    { s | week = 50, tick = 3, pottering = pottering }
