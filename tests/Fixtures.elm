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
  "plants": [{
    "id": "potato", "name": "Potatoes", "kind": "veg", "tender": false,
    "sowSeasons": ["early_spring", "main_sowing"], "stageWeeks": [2, 3, 5, 5],
    "waterPerDay": 1, "harvest": { "meter": 4 }
  }],
  "seasons": [
    { "id": "late_autumn", "name": "Late autumn", "firstWeek": 1, "lastWeek": 5, "ticksPerWeek": 4, "growth": 0.4 },
    { "id": "main_sowing", "name": "Main sowing", "firstWeek": 6, "lastWeek": 40, "ticksPerWeek": 4, "growth": 1.0 },
    { "id": "summer", "name": "Summer", "firstWeek": 41, "lastWeek": 51, "ticksPerWeek": 4, "growth": 1.2 }
  ],
  "meter": { "start": 50, "floor": 10, "ceiling": 100, "maxDropPerWeek": 10, "sprout": 1,
             "firstHarvestBonus": 2, "thirsty": -1, "plantDied": -3 },
  "rules": { "startMoisture": 2, "maxMoisture": 4, "bedSlots": 3, "goneOverWeeks": 3,
             "outOfSeasonModifier": 0.3, "summerEvaporation": 1, "lastWeek": 51 }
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
