module Sim.Jobs exposing (available, harvestBonus, tiedIn)

{-| The gardener's jobs: a small thing to do at the right moment, which gives
+1 meter and a small bonus. A job is optional and only shows when it is due.

Jobs are named in `content/plants.json` (the `job` field) and their timing
lives here: the job is due at a stage, and earthing up waits for the last frost.
-}

import Content exposing (Plant)
import Sim.Plants as Plants
import Sim.State exposing (GameState, PlantState, Stage(..))


{-| Is this plant's job due now, and not yet done?
-}
available : GameState -> PlantState -> Bool
available s ps =
    case plantOf s ps of
        Just ( plant, job ) ->
            -- a blighted plant wants lifting, not tending
            not ps.jobDone && not ps.blighted && dueAt job s ps plant

        Nothing ->
            False


dueAt : String -> GameState -> PlantState -> Plant -> Bool
dueAt job s ps plant =
    let
        stage =
            Plants.stage plant ps.points
    in
    case job of
        "earth_up" ->
            stage == Growing && s.week >= s.content.rules.lastFrostWeek

        "thin_out" ->
            stage == Sprout

        "tie_in" ->
            stage == Growing

        _ ->
            False


{-| The extra value a finished job adds to the harvest.
-}
harvestBonus : Plant -> Int
harvestBonus plant =
    case plant.job of
        Just "earth_up" ->
            1

        Just "thin_out" ->
            1

        _ ->
            0


{-| Tied-in plants are much less likely to be flattened by a gale.
-}
tiedIn : PlantState -> Content.Plant -> Bool
tiedIn ps plant =
    ps.jobDone && plant.job == Just "tie_in"


plantOf : GameState -> PlantState -> Maybe ( Plant, String )
plantOf s ps =
    case Content.plantById ps.plant s.content of
        Just plant ->
            Maybe.map (\job -> ( plant, job )) plant.job

        Nothing ->
            Nothing
