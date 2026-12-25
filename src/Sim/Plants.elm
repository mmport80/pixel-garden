module Sim.Plants exposing (byCalendar, keeps, pointCap, stage, totalPoints, weeklyGrowth)

import Content exposing (Plant, Rules, Season)
import Sim.Garden exposing (Place(..))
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


{-| How many weeks a ripe crop keeps: carrots in the ground for weeks, peas barely one. -}
keeps : Rules -> Plant -> Int
keeps rules plant =
    Maybe.withDefault rules.goneOverWeeks plant.keepsWeeks


{-| A bulb's points in week w: raised to Mature from its matureBy week and to
Ready from its readyBy week, so tulips flower in April and garlic is up by July.
Only for bulbs planted in season; one planted late grows on its points alone.
-}
byCalendar : Int -> Plant -> Float -> Float
byCalendar week plant points =
    case plant.stageWeeks of
        [ a, b, c, _ ] ->
            if Maybe.map ((>=) week) plant.readyBy == Just True then
                max points (totalPoints plant)

            else if Maybe.map ((>=) week) plant.matureBy == Just True then
                max points (a + b + c)

            else
                points

        _ ->
            points


{-| The most points a plant can hold. A windowsill plant stops just short of
Mature, so it stays at Growing until it is moved out.
-}
pointCap : Place -> Plant -> Float
pointCap place plant =
    case ( place, plant.stageWeeks ) of
        ( Windowsill, [ a, b, c, _ ] ) ->
            a + b + c - 0.001

        _ ->
            totalPoints plant


{-| Season multiplier x place rate x plant modifier, for one week.
-}
weeklyGrowth : Rules -> Place -> Bool -> Season -> PlantState -> Float
weeklyGrowth rules place covered season ps =
    let
        placeRate =
            case place of
                Bed _ ->
                    if covered then
                        season.growth * rules.coverGrowth

                    else
                        season.growth

                Greenhouse ->
                    clamp rules.greenhouseMinGrowth
                        rules.greenhouseMaxGrowth
                        (season.growth + rules.greenhouseGrowthBonus)

                Windowsill ->
                    season.growth * rules.windowsillGrowth

        plantModifier =
            if ps.outOfSeason then
                rules.outOfSeasonModifier

            else
                1.0
    in
    placeRate * plantModifier
