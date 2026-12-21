module RealContent exposing (json)

{-| Generated from content/*.json by scripts/gen-real-content.mjs. Do not edit.
-}


json : String
json =
    """{
  "plants": [
    {
      "id": "garlic",
      "name": "Garlic",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": true,
      "rotProof": true,
      "sowSeasons": [
        "late_autumn"
      ],
      "stageWeeks": [
        3,
        6,
        7,
        8
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#E8E0C8"
    },
    {
      "id": "tulip",
      "name": "Tulips",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": true,
      "rotProof": true,
      "sowSeasons": [
        "late_autumn"
      ],
      "stageWeeks": [
        2,
        2,
        3,
        2.5
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#E05A8A"
    },
    {
      "id": "potato_early",
      "name": "First early potatoes",
      "tender": false,
      "tall": false,
      "blightProne": true,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "early_spring"
      ],
      "stageWeeks": [
        2,
        3,
        5,
        5
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#D8B060"
    },
    {
      "id": "potato_maincrop",
      "name": "Maincrop potatoes",
      "tender": false,
      "tall": false,
      "blightProne": true,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        3,
        5,
        10,
        10
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#B88A50"
    },
    {
      "id": "tomato",
      "name": "Tomatoes",
      "tender": true,
      "tall": true,
      "blightProne": true,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "winter",
        "early_spring",
        "main_sowing"
      ],
      "stageWeeks": [
        3,
        5,
        9,
        10
      ],
      "waterNeed": 2,
      "harvestMeter": 4,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#D84A3A"
    },
    {
      "id": "chilli",
      "name": "Chillies",
      "tender": true,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "winter",
        "early_spring"
      ],
      "stageWeeks": [
        3,
        6,
        10,
        10
      ],
      "waterNeed": 2,
      "harvestMeter": 5,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#C83A2A"
    },
    {
      "id": "courgette",
      "name": "Courgettes",
      "tender": true,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "early_spring",
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        3,
        5,
        5
      ],
      "waterNeed": 2,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 1,
      "neverOver": false,
      "colour": "#3F6A3A"
    },
    {
      "id": "pea",
      "name": "Peas",
      "tender": false,
      "tall": true,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "early_spring",
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        3,
        3,
        3
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#7ACB4A"
    },
    {
      "id": "carrot",
      "name": "Carrots",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        3,
        4,
        3
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#E88A2A"
    },
    {
      "id": "beetroot",
      "name": "Beetroot",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        3,
        3,
        3
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#9A2A4A"
    },
    {
      "id": "lettuce",
      "name": "Lettuce",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "early_spring",
        "main_sowing",
        "summer"
      ],
      "stageWeeks": [
        1,
        2,
        2,
        2
      ],
      "waterNeed": 2,
      "harvestMeter": 1,
      "regrowPicks": 2,
      "regrowPoints": 2,
      "neverOver": false,
      "colour": "#8AD06A"
    },
    {
      "id": "chard",
      "name": "Chard",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing",
        "summer"
      ],
      "stageWeeks": [
        2,
        3,
        3,
        3
      ],
      "waterNeed": 1,
      "harvestMeter": 1,
      "regrowPicks": 3,
      "regrowPoints": 3,
      "neverOver": false,
      "colour": "#E0507A"
    },
    {
      "id": "sunflower",
      "name": "Sunflowers",
      "tender": false,
      "tall": true,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        4,
        7,
        7
      ],
      "waterNeed": 2,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "colour": "#F2C230"
    },
    {
      "id": "sweet_pea",
      "name": "Sweet peas",
      "tender": false,
      "tall": true,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "winter",
        "early_spring"
      ],
      "stageWeeks": [
        3,
        4,
        5,
        6
      ],
      "waterNeed": 2,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 3,
      "neverOver": true,
      "colour": "#B070E0"
    },
    {
      "id": "marigold",
      "name": "Marigolds",
      "tender": true,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        2,
        4,
        4
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 4,
      "neverOver": true,
      "colour": "#F09A20"
    },
    {
      "id": "cosmos",
      "name": "Cosmos",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        2,
        4,
        4
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 4,
      "neverOver": true,
      "colour": "#F08AC0"
    },
    {
      "id": "nasturtium",
      "name": "Nasturtiums",
      "tender": true,
      "tall": false,
      "blightProne": false,
      "frostProof": false,
      "rotProof": false,
      "sowSeasons": [
        "main_sowing"
      ],
      "stageWeeks": [
        2,
        2,
        4,
        4
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 4,
      "neverOver": true,
      "colour": "#F0A040"
    }
  ],
  "seasons": [
    {
      "id": "late_autumn",
      "name": "Late autumn",
      "firstWeek": 1,
      "lastWeek": 5,
      "ticksPerWeek": 600,
      "growth": 0.4
    },
    {
      "id": "winter",
      "name": "Winter",
      "firstWeek": 6,
      "lastWeek": 18,
      "ticksPerWeek": 300,
      "growth": 0.25
    },
    {
      "id": "early_spring",
      "name": "Early spring",
      "firstWeek": 19,
      "lastWeek": 22,
      "ticksPerWeek": 700,
      "growth": 0.6
    },
    {
      "id": "main_sowing",
      "name": "Main sowing",
      "firstWeek": 23,
      "lastWeek": 31,
      "ticksPerWeek": 900,
      "growth": 1
    },
    {
      "id": "summer",
      "name": "Summer",
      "firstWeek": 32,
      "lastWeek": 44,
      "ticksPerWeek": 900,
      "growth": 1.2
    },
    {
      "id": "autumn",
      "name": "Autumn",
      "firstWeek": 45,
      "lastWeek": 51,
      "ticksPerWeek": 700,
      "growth": 0.8
    }
  ],
  "meter": {
    "start": 50,
    "floor": 10,
    "ceiling": 100,
    "maxDropPerWeek": 10,
    "sprout": 1,
    "firstHarvestBonus": 2,
    "thirsty": -1,
    "plantDied": -3,
    "flattened": -2
  },
  "rules": {
    "startMoisture": 2,
    "maxMoisture": 4,
    "goneOverWeeks": 3,
    "outOfSeasonModifier": 0.3,
    "summerEvaporation": 1,
    "lastWeek": 51,
    "greenhouseGrowthBonus": 0.3,
    "greenhouseMinGrowth": 0.6,
    "greenhouseMaxGrowth": 1.2,
    "greenhouseMaxWater": 3,
    "greenhouseDrop": 1,
    "windowsillGrowth": 0.7,
    "windowsillDrop": 1,
    "drizzleWater": 1,
    "heavyRainWater": 2,
    "snowWater": 1,
    "sunnyExtraDrop": 1,
    "lastFrostWeek": 30,
    "noGaleWeek": 43,
    "hardyFrostChance": 0.5,
    "flattenChance": 0.4,
    "coverGrowth": 0.9,
    "coverSunnyWeeks": 2,
    "coverSunnyDrop": 2,
    "soggyWeeksToRot": 2,
    "rotChance": 0.25,
    "blightRainWeeks": 2,
    "blightChance": 0.4,
    "greenhouseBlightChance": 0.1
  },
  "palettes": {
    "late_autumn": {
      "sky": "#9AA8A0",
      "ground": "#5E7048",
      "soil": "#4A3428",
      "path": "#8A8478",
      "foliage": "#4E5A3A"
    },
    "winter": {
      "sky": "#8A9BB0",
      "ground": "#4E6040",
      "soil": "#3A2C24",
      "path": "#7A7C7C",
      "foliage": "#3E5035"
    },
    "early_spring": {
      "sky": "#A8C8D8",
      "ground": "#6A9A48",
      "soil": "#5A4030",
      "path": "#A09A8A",
      "foliage": "#7AAA4A"
    },
    "main_sowing": {
      "sky": "#A8D0E0",
      "ground": "#6EA850",
      "soil": "#6A4A34",
      "path": "#A8A090",
      "foliage": "#7FBF5A"
    },
    "summer": {
      "sky": "#8FC8E8",
      "ground": "#8A9A50",
      "soil": "#7A5A3A",
      "path": "#B8AC90",
      "foliage": "#4E8F3A"
    },
    "autumn": {
      "sky": "#D8B880",
      "ground": "#8A8A48",
      "soil": "#5A4030",
      "path": "#9A8A70",
      "foliage": "#A8702A"
    }
  },
  "weather": {
    "late_autumn": {
      "sunny": 15,
      "drizzle": 35,
      "heavy": 25,
      "frost": 15,
      "gale": 10,
      "snow": 0
    },
    "winter": {
      "sunny": 15,
      "drizzle": 35,
      "heavy": 20,
      "frost": 20,
      "gale": 7,
      "snow": 3
    },
    "early_spring": {
      "sunny": 20,
      "drizzle": 35,
      "heavy": 15,
      "frost": 20,
      "gale": 10,
      "snow": 0
    },
    "main_sowing": {
      "sunny": 30,
      "drizzle": 35,
      "heavy": 15,
      "frost": 5,
      "gale": 15,
      "snow": 0
    },
    "summer": {
      "sunny": 40,
      "drizzle": 35,
      "heavy": 15,
      "frost": 0,
      "gale": 10,
      "snow": 0
    },
    "autumn": {
      "sunny": 25,
      "drizzle": 35,
      "heavy": 20,
      "frost": 5,
      "gale": 15,
      "snow": 0
    }
  }
}"""
