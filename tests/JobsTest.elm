module JobsTest exposing (suite)

{-| The gardener's jobs: when they are due, what doing one does, and that
each one is done once.
-}

import Content
import Expect
import Fixtures exposing (content, fresh)
import Sim.Jobs as Jobs
import Sim.State exposing (..)
import Sim.Step as Step
import Test exposing (Test, describe, test)


{-| A potato in the Growing stage (points 7 are past Sprout and short of Mature).
-}
potato : PlantState
potato =
    { plant = "potato", points = 7, drooped = False, readyWeeks = 0, outOfSeason = False, regrowsLeft = 0, flattened = False, blighted = False, jobDone = False, weeds = False, slugs = False }


withPotatoAt : Int -> GameState
withPotatoAt week =
    let
        s =
            fresh week
    in
    { s | slots = List.indexedMap (\i slot -> if i == 0 then Occupied potato else slot) s.slots }


suite : Test
suite =
    describe "jobs"
        [ test "earthing up is due in the growing stage after the last frost" <|
            \_ ->
                case List.head (withPotatoAt 40).slots of
                    Just (Occupied ps) ->
                        Jobs.available (withPotatoAt 40) ps |> Expect.equal True

                    _ ->
                        Expect.fail "no potato"
        , test "earthing up waits for the last frost" <|
            \_ ->
                case List.head (withPotatoAt 3).slots of
                    Just (Occupied ps) ->
                        Jobs.available (withPotatoAt 3) ps |> Expect.equal False

                    _ ->
                        Expect.fail "no potato"
        , test "doing the job gives a meter point and keeps the plant growing" <|
            \_ ->
                let
                    before =
                        withPotatoAt 40

                    ( after, _ ) =
                        Step.apply (SelectTool Hands) before
                            |> (\( s, _ ) -> Step.apply (TapSlot 0) s)
                in
                Expect.all
                    [ \_ -> after.meter |> Expect.equal (before.meter + 1)
                    , \_ ->
                        case List.head after.slots of
                            Just (Occupied ps) -> ps.jobDone |> Expect.equal True
                            _ -> Expect.fail "the plant was taken out, not just tended"
                    ]
                    ()
        , test "a job is only done once" <|
            \_ ->
                let
                    ( once, _ ) =
                        Step.apply (SelectTool Hands) (withPotatoAt 40)
                            |> (\( s, _ ) -> Step.apply (TapSlot 0) s)

                    ( twice, _ ) =
                        Step.apply (TapSlot 0) once
                in
                case List.head twice.slots of
                    Just (Occupied ps) -> Jobs.available twice ps |> Expect.equal False
                    _ -> Expect.fail "no potato"
        , test "earthing up adds one to the harvest value" <|
            \_ ->
                case Content.plantById "potato" content of
                    Just plant -> Jobs.harvestBonus plant |> Expect.equal 1
                    Nothing -> Expect.fail "no potato in the fixtures"
        ]
