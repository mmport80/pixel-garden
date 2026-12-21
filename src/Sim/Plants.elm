module Sim.Plants exposing (stage, totalPoints, weeklyGrowth)

import Content exposing (Plant, Season)
import Sim.State exposing (PlantState, Stage(..))


totalPoints : Plant -> Float
totalPoints plant =
    List.sum plant.stageWeeks


{-| Stage from collected points; the four numbers in `stageWeeks` are the
points needed for each step, so Ready starts at their sum.
-}
stage : Plant -> Float -> Stage
stage plant points =
    case plant.stageWeeks of
        [ a, b, c, d ] ->
            if points < a then
                Seed

            else if points < a + b then
                Sprout

            else if points < a + b + c then
                Growing

            else if points < a + b + c + d then
                Mature

            else
                Ready

        _ ->
            Seed


{-| Season multiplier x place modifier x plant modifier. The place modifier is
1.0 for the open bed for now (compost, fleece and greenhouse come later).
-}
weeklyGrowth : Float -> Season -> PlantState -> Float
weeklyGrowth outOfSeasonModifier season ps =
    let
        plantModifier =
            if ps.outOfSeason then
                outOfSeasonModifier

            else
                1.0
    in
    season.growth * 1.0 * plantModifier
