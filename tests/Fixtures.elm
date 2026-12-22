module Fixtures exposing (content, fresh)

{-| A small copy of the real content, so the tests don't touch the filesystem.
Keep in step with `content/*.json`. `tests/RealContent.elm` holds the real files.
-}

import Content exposing (Content)
import Json.Decode as D
import Sim.State as State exposing (GameState)


json : String
json =
    """
{
  "plants": [
    { "id": "potato", "name": "Potatoes", "tender": false, "tall": false, "blightProne": true, "frostProof": false, "rotProof": false,
      "sowSeasons": ["early_spring", "main_sowing"], "stageWeeks": [2, 3, 5, 5], "waterNeed": 1,
      "harvestMeter": 4, "regrowPicks": 0, "regrowPoints": 0, "neverOver": false, "colour": "#D8B060", "job": "earth_up" },
    { "id": "lettuce", "name": "Lettuce", "tender": false, "tall": false, "blightProne": false, "frostProof": false, "rotProof": false,
      "sowSeasons": ["main_sowing"], "stageWeeks": [1, 2, 2, 2], "waterNeed": 1,
      "harvestMeter": 1, "regrowPicks": 2, "regrowPoints": 2, "neverOver": false, "colour": "#8AD06A" },
    { "id": "sunflower", "name": "Sunflowers", "tender": false, "tall": true, "blightProne": false, "frostProof": false, "rotProof": false,
      "sowSeasons": ["main_sowing"], "stageWeeks": [2, 4, 7, 7], "waterNeed": 1,
      "harvestMeter": 3, "regrowPicks": 0, "regrowPoints": 0, "neverOver": false, "colour": "#F2C230", "job": "tie_in" },
    { "id": "courgette", "name": "Courgettes", "tender": true, "tall": false, "blightProne": false, "frostProof": false, "rotProof": false,
      "sowSeasons": ["main_sowing"], "stageWeeks": [2, 3, 5, 5], "waterNeed": 1,
      "harvestMeter": 2, "regrowPicks": 0, "regrowPoints": 0, "neverOver": false, "colour": "#3F6A3A" },
    { "id": "garlic", "name": "Garlic", "tender": false, "tall": false, "blightProne": false, "frostProof": true, "rotProof": true,
      "sowSeasons": ["late_autumn"], "stageWeeks": [3, 6, 7, 8], "waterNeed": 1,
      "harvestMeter": 3, "regrowPicks": 0, "regrowPoints": 0, "neverOver": false, "colour": "#E8E0C8" }
  ],
  "seasons": [
    { "id": "late_autumn", "name": "Late autumn", "firstWeek": 1, "lastWeek": 5, "ticksPerWeek": 4, "growth": 0.4, "indoorDrying": false },
    { "id": "main_sowing", "name": "Main sowing", "firstWeek": 6, "lastWeek": 40, "ticksPerWeek": 4, "growth": 1.0 },
    { "id": "summer", "name": "Summer", "firstWeek": 41, "lastWeek": 51, "ticksPerWeek": 4, "growth": 1.2 }
  ],
  "meter": { "start": 50, "floor": 10, "ceiling": 100, "maxDropPerWeek": 10, "sprout": 1,
             "firstHarvestBonus": 2, "thirsty": -1, "plantDied": -3, "flattened": -2 },
  "rules": { "startMoisture": 2, "maxMoisture": 4, "goneOverWeeks": 3,
             "outOfSeasonModifier": 0.3, "summerEvaporation": 1, "lastWeek": 51,
             "greenhouseGrowthBonus": 0.3, "greenhouseMinGrowth": 0.6, "greenhouseMaxGrowth": 1.2,
             "greenhouseMaxWater": 3, "greenhouseDrop": 1, "windowsillGrowth": 0.7, "windowsillDrop": 1,
             "drizzleWater": 1, "heavyRainWater": 2, "snowWater": 1, "sunnyExtraDrop": 1,
             "lastFrostWeek": 30, "noGaleWeek": 43, "hardyFrostChance": 0.5, "flattenChance": 0.4,
             "coverGrowth": 0.9, "coverSunnyWeeks": 2, "coverSunnyDrop": 2, "soggyWeeksToRot": 2,
             "rotChance": 0.25, "blightRainWeeks": 2, "blightChance": 0.4, "greenhouseBlightChance": 0.1 },
  "palettes": {
    "late_autumn": { "sky": "#9AA8A0", "ground": "#5E7048", "soil": "#4A3428", "path": "#8A8478", "foliage": "#4E5A3A" },
    "main_sowing": { "sky": "#A8D0E0", "ground": "#6EA850", "soil": "#6A4A34", "path": "#A8A090", "foliage": "#7FBF5A" },
    "summer": { "sky": "#8FC8E8", "ground": "#8A9A50", "soil": "#7A5A3A", "path": "#B8AC90", "foliage": "#4E8F3A" }
  },
  "weather": {
    "late_autumn": { "sunny": 100, "drizzle": 0, "heavy": 0, "frost": 0, "gale": 0, "snow": 0 },
    "main_sowing": { "sunny": 100, "drizzle": 0, "heavy": 0, "frost": 0, "gale": 0, "snow": 0 },
    "summer": { "sunny": 100, "drizzle": 0, "heavy": 0, "frost": 0, "gale": 0, "snow": 0 }
  },
  "story": [
    { "week": 2, "caption": "Test beat", "meter": 0, "lines": [["You", "Hello."]] },
    { "week": 5, "caption": "Second beat", "meter": 0, "lines": [["You", "Again."]] }
  ],
  "cameos": [
    { "id": "son", "name": "Son", "chance": 100, "meter": 0, "lines": ["Look!"] },
    { "id": "cat", "name": "Cat", "chance": 0, "meter": 0, "lines": ["Meow."] }
  ],
  "hints": [
    { "id": "frost", "priority": "urgent", "text": "Frost tonight!" },
    { "id": "gale", "priority": "urgent", "text": "Big wind!" },
    { "id": "parched", "priority": "high", "text": "Parched." },
    { "id": "job-slugs", "priority": "job", "text": "Slugs on the {crop}!" },
    { "id": "job-water", "priority": "job", "text": "Water the {crop}." },
    { "id": "sow", "priority": "job", "text": "Sow something." },
    { "id": "rest", "priority": "job", "text": "All grand." }
  ],
  "show": {
    "showWeek": 43,
    "defaultBonus": 3,
    "bonuses": { "chilli": 8, "tomato": 6, "sunflower": 6, "sweet_pea": 5 },
    "rosettes": [
      { "name": "First prize", "colour": "red", "min": 90, "line": "Best." },
      { "name": "Second prize", "colour": "blue", "min": 75, "line": "Close." },
      { "name": "Third prize", "colour": "yellow", "min": 60, "line": "Fine." },
      { "name": "Highly commended", "colour": "green", "min": 0, "line": "Proud." }
    ],
    "presents": [
      { "id": "pots", "meter": 70, "text": "Pots." },
      { "id": "gnome", "meter": 85, "text": "Gnome." }
    ],
    "cameosPerWeek": 2,
    "closing": "Closing."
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
