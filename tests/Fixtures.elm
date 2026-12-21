module Fixtures exposing (content, fresh)

{-| A small copy of the real content, so the tests don't touch the filesystem.
Keep in step with `content/*.json`; `npm run build` decodes the real files.
-}

import Content exposing (Content)
import Json.Decode as D
import Sim.State as State exposing (GameState)


json : String
json =
    """
{
  "plants": [
    { "id": "potato", "name": "Potatoes", "tender": false,
      "sowSeasons": ["early_spring", "main_sowing"], "stageWeeks": [2, 3, 5, 5], "waterNeed": 1,
      "harvestMeter": 4, "regrowPicks": 0, "regrowPoints": 0, "neverOver": false, "colour": "#D8B060" },
    { "id": "lettuce", "name": "Lettuce", "tender": false,
      "sowSeasons": ["main_sowing"], "stageWeeks": [1, 2, 2, 2], "waterNeed": 1,
      "harvestMeter": 1, "regrowPicks": 2, "regrowPoints": 2, "neverOver": false, "colour": "#8AD06A" }
  ],
  "seasons": [
    { "id": "late_autumn", "name": "Late autumn", "firstWeek": 1, "lastWeek": 5, "ticksPerWeek": 4, "growth": 0.4 },
    { "id": "main_sowing", "name": "Main sowing", "firstWeek": 6, "lastWeek": 40, "ticksPerWeek": 4, "growth": 1.0 },
    { "id": "summer", "name": "Summer", "firstWeek": 41, "lastWeek": 51, "ticksPerWeek": 4, "growth": 1.2 }
  ],
  "meter": { "start": 50, "floor": 10, "ceiling": 100, "maxDropPerWeek": 10, "sprout": 1,
             "firstHarvestBonus": 2, "thirsty": -1, "plantDied": -3 },
  "rules": { "startMoisture": 2, "maxMoisture": 4, "goneOverWeeks": 3,
             "outOfSeasonModifier": 0.3, "summerEvaporation": 1, "lastWeek": 51,
             "greenhouseGrowthBonus": 0.3, "greenhouseMinGrowth": 0.6, "greenhouseMaxGrowth": 1.2,
             "greenhouseMaxWater": 3, "greenhouseDrop": 1, "windowsillGrowth": 0.7, "windowsillDrop": 1 },
  "palettes": {
    "late_autumn": { "sky": "#9AA8A0", "ground": "#5E7048", "soil": "#4A3428", "path": "#8A8478", "foliage": "#4E5A3A" },
    "main_sowing": { "sky": "#A8D0E0", "ground": "#6EA850", "soil": "#6A4A34", "path": "#A8A090", "foliage": "#7FBF5A" },
    "summer": { "sky": "#8FC8E8", "ground": "#8A9A50", "soil": "#7A5A3A", "path": "#B8AC90", "foliage": "#4E8F3A" }
  }
}
"""


content : Content
content =
    case D.decodeString Content.decoder json of
        Ok c ->
            c

        Err e ->
            Debug.todo (D.errorToString e)


fresh : Int -> GameState
fresh week =
    State.new content 42 week
