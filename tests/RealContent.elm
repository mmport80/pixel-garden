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
      "readyBy": 36,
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
      "keepsWeeks": 4,
      "colour": "#E8E0C8"
    },
    {
      "id": "tulip",
      "name": "Tulips",
      "pick": "cut",
      "tender": false,
      "tall": false,
      "blightProne": false,
      "frostProof": true,
      "rotProof": true,
      "matureBy": 22,
      "readyBy": 24,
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
      "keepsWeeks": 3,
      "colour": "#E05A8A"
    },
    {
      "id": "potato_early",
      "name": "First early potatoes",
      "short": "Earlies",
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
        2,
        4,
        3
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "keepsWeeks": 6,
      "colour": "#D8B060",
      "job": "earth_up"
    },
    {
      "id": "potato_maincrop",
      "name": "Maincrop potatoes",
      "short": "Maincrop",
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
        4,
        8,
        7
      ],
      "waterNeed": 1,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "keepsWeeks": 8,
      "colour": "#B88A50",
      "job": "earth_up"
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
        "early_spring",
        "main_sowing"
      ],
      "stageWeeks": [
        3,
        4,
        7,
        7
      ],
      "waterNeed": 2,
      "harvestMeter": 4,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "keepsWeeks": 3,
      "colour": "#D84A3A",
      "job": "tie_in"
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
      "keepsWeeks": 6,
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
        2,
        3,
        3
      ],
      "waterNeed": 2,
      "harvestMeter": 2,
      "regrowPicks": 99,
      "regrowPoints": 1,
      "neverOver": false,
      "keepsWeeks": 2,
      "colour": "#3F6A3A",
      "slugProne": true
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
      "keepsWeeks": 2,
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
        2
      ],
      "waterNeed": 1,
      "harvestMeter": 2,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "keepsWeeks": 8,
      "colour": "#E88A2A",
      "job": "thin_out"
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
      "keepsWeeks": 5,
      "colour": "#9A2A4A",
      "job": "thin_out",
      "slugProne": true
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
      "keepsWeeks": 2,
      "colour": "#8AD06A",
      "slugProne": true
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
      "keepsWeeks": 6,
      "colour": "#E0507A",
      "slugProne": true
    },
    {
      "id": "sunflower",
      "name": "Sunflowers",
      "pick": "cut",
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
        3,
        5,
        5
      ],
      "waterNeed": 2,
      "harvestMeter": 3,
      "regrowPicks": 0,
      "regrowPoints": 0,
      "neverOver": false,
      "keepsWeeks": 4,
      "colour": "#F2C230",
      "job": "tie_in"
    },
    {
      "id": "sweet_pea",
      "name": "Sweet peas",
      "pick": "cut",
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
      "colour": "#B070E0",
      "job": "tie_in"
    },
    {
      "id": "marigold",
      "name": "Marigolds",
      "pick": "deadhead",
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
      "pick": "cut",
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
      "pick": "cut",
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
      "ticksPerWeek": 400,
      "growth": 0.4,
      "indoorDrying": false,
      "daylight": 3,
      "music": "autumn"
    },
    {
      "id": "winter",
      "name": "Winter",
      "firstWeek": 6,
      "lastWeek": 18,
      "ticksPerWeek": 150,
      "growth": 0.25,
      "indoorDrying": false,
      "daylight": 2,
      "music": "winter"
    },
    {
      "id": "early_spring",
      "name": "Early spring",
      "firstWeek": 19,
      "lastWeek": 22,
      "ticksPerWeek": 700,
      "growth": 0.6,
      "indoorDrying": true,
      "daylight": 4,
      "music": "spring"
    },
    {
      "id": "main_sowing",
      "name": "Main sowing",
      "firstWeek": 23,
      "lastWeek": 31,
      "ticksPerWeek": 1000,
      "growth": 1,
      "indoorDrying": true,
      "daylight": 6,
      "music": "spring"
    },
    {
      "id": "summer",
      "name": "Summer",
      "firstWeek": 32,
      "lastWeek": 44,
      "ticksPerWeek": 1000,
      "growth": 1.2,
      "indoorDrying": true,
      "daylight": 7,
      "music": "summer"
    },
    {
      "id": "autumn",
      "name": "Autumn",
      "firstWeek": 45,
      "lastWeek": 51,
      "ticksPerWeek": 800,
      "growth": 0.8,
      "indoorDrying": true,
      "daylight": 5,
      "music": "autumn"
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
    "flattened": -2,
    "weeded": 1,
    "slugsPicked": 1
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
    "greenhouseMaxWater": 4,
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
    "greenhouseBlightChance": 0.1,
    "weedChance": 0.2,
    "emptyWeedChance": 0.25,
    "weedMinGrowth": 0.6,
    "weedGrowth": 0.5,
    "slugChance": 0.35,
    "slugBite": 0.5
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
  },
  "story": [
    {
      "week": 1,
      "caption": "Putting the garden to bed",
      "meter": 2,
      "lines": [
        [
          "T",
          "Mum, the pumpkin's gone soft on the step."
        ],
        [
          "You",
          "Right. Garlic first, then the tulips along the wall."
        ]
      ]
    },
    {
      "week": 2,
      "caption": "Compost",
      "meter": 2,
      "lines": [
        [
          "You",
          "Compost on the empty beds. Mind the robin, he's right behind the spade."
        ]
      ]
    },
    {
      "week": 3,
      "caption": "Leaves",
      "meter": 2,
      "lines": [
        [
          "You",
          "Leaves into the leaf-mould bag. Fleece over the kale, the forecast is turning."
        ]
      ]
    },
    {
      "week": 7,
      "caption": "Seed catalogues",
      "meter": 2,
      "lines": [
        [
          "You",
          "Circling next year's seeds by the window. The sweet peas are coming back."
        ]
      ]
    },
    {
      "week": 8,
      "caption": "Christmas",
      "meter": 2,
      "lines": [
        [
          "You",
          "Holly wreath on the back door. The robin has taken the spade handle."
        ]
      ]
    },
    {
      "week": 9,
      "caption": "T turns six",
      "meter": 2,
      "cue": "birthday",
      "lines": [
        [
          "T",
          "I'm six! Can I sow the cress? Can I give it a face?"
        ],
        [
          "You",
          "Eggshell on the windowsill, and the kale is for the birthday dinner."
        ]
      ]
    },
    {
      "week": 10,
      "caption": "Cress hair",
      "meter": 2,
      "lines": [
        [
          "T",
          "Mum, look! My egg on the windowsill's grown cress hair!"
        ],
        [
          "T",
          "He's called Gerald."
        ]
      ]
    },
    {
      "week": 12,
      "caption": "E's birthday",
      "meter": 2,
      "cue": "birthday",
      "lines": [
        [
          "E",
          "Cake and coffee on the bench, and a bird feeder. Blue tits!"
        ]
      ]
    },
    {
      "week": 15,
      "caption": "Chitting",
      "meter": 2,
      "lines": [
        [
          "You",
          "Seed potatoes in egg boxes. Tomatoes and chillies into the greenhouse."
        ]
      ]
    },
    {
      "week": 17,
      "caption": "First bee",
      "meter": 2,
      "lines": [
        [
          "You",
          "The crocuses are open, and a bumblebee has found them."
        ]
      ]
    },
    {
      "week": 20,
      "caption": "St Patrick's Day",
      "meter": 2,
      "lines": [
        [
          "Sean",
          "Paddy's Day, spuds in."
        ]
      ]
    },
    {
      "week": 21,
      "caption": "Daffodils",
      "meter": 2,
      "lines": [
        [
          "You",
          "The daffodils along the wall are out."
        ]
      ]
    },
    {
      "week": 24,
      "caption": "Her tulips",
      "meter": 2,
      "lines": [
        [
          "You",
          "The tulips I planted in November are in flower."
        ]
      ]
    },
    {
      "week": 27,
      "caption": "Hardening off",
      "meter": 2,
      "lines": [
        [
          "You",
          "Seedlings out by day and back in at night, for a week."
        ]
      ]
    },
    {
      "week": 30,
      "caption": "Last frost",
      "meter": 2,
      "lines": [
        [
          "Sean",
          "That's the last of the frost."
        ],
        [
          "You",
          "Tomatoes and courgettes out, and earth up the potatoes."
        ]
      ]
    },
    {
      "week": 34,
      "caption": "First earlies",
      "meter": 2,
      "lines": [
        [
          "T",
          "Treasure! Buried treasure!"
        ]
      ]
    },
    {
      "week": 37,
      "caption": "Her garlic",
      "meter": 2,
      "lines": [
        [
          "You",
          "The garlic I planted in November, plaited and hung in the shed."
        ]
      ]
    },
    {
      "week": 39,
      "caption": "Blight warning",
      "meter": 2,
      "lines": [
        [
          "Radio",
          "A blight warning for the midlands: damp, mild weather ahead."
        ]
      ]
    },
    {
      "week": 43,
      "caption": "Garden Show",
      "meter": 2,
      "cue": "show",
      "lines": [
        [
          "You",
          "Entry in, and the judges are coming round."
        ]
      ]
    },
    {
      "week": 51,
      "caption": "Sister's birthday",
      "meter": 0,
      "lines": []
    }
  ],
  "cameos": [
    {
      "id": "son",
      "name": "T",
      "chance": 35,
      "meter": 2,
      "lines": [
        "Look, the robin!",
        "Can I help? I can help.",
        {
          "text": "I'm going to be taller than the sunflowers.",
          "from": 27
        }
      ]
    },
    {
      "id": "husband",
      "name": "E",
      "chance": 25,
      "meter": 0,
      "lines": [
        "Coffee's on the bench.",
        "Want a hand with the basket?"
      ]
    },
    {
      "id": "cat",
      "name": "Sean's cat",
      "chance": 20,
      "meter": 1,
      "lines": [
        "On the wall again, watching you dig.",
        "Napped in the fresh bed. Again."
      ]
    },
    {
      "id": "neighbour",
      "name": "Sean",
      "chance": 15,
      "meter": 1,
      "lines": [
        "Grand soft day for it.",
        "Great drying out today."
      ]
    }
  ],
  "hints": [
    {
      "id": "frost",
      "priority": "urgent",
      "text": "Frost tonight, cover those seedlings!"
    },
    {
      "id": "gale",
      "priority": "urgent",
      "text": "Big wind coming. Throw a fleece over those sunflowers."
    },
    {
      "id": "blight",
      "priority": "urgent",
      "text": "That's blight weather. Lift what you can."
    },
    {
      "id": "parched",
      "priority": "high",
      "text": "Those plants look parched."
    },
    {
      "id": "over",
      "priority": "high",
      "text": "Get those peas picked before they go over."
    },
    {
      "id": "job-harvest",
      "priority": "job",
      "text": "Harvest time for the {crop}. Tap the bed and C will pick."
    },
    {
      "id": "job-cut",
      "priority": "job",
      "text": "The {crop} are in flower. Tap the bed and C will cut some for the house."
    },
    {
      "id": "job-deadhead",
      "priority": "job",
      "text": "The {crop} are going over. Tap the bed and C will deadhead them."
    },
    {
      "id": "job-cover",
      "priority": "job",
      "text": "Cold on the way for the {crop}. Tap the bed to throw a fleece over."
    },
    {
      "id": "job-slugs",
      "priority": "job",
      "text": "Slugs on the {crop}! Tap the bed and C will pick them off."
    },
    {
      "id": "job-weeds-empty",
      "priority": "job",
      "text": "Weeds coming up in an empty spot. Tap it and C will pull them, then you can sow."
    },
    {
      "id": "job-weeds",
      "priority": "job",
      "text": "Weeds in among the {crop}. Tap the bed to pull them."
    },
    {
      "id": "job-water",
      "priority": "job",
      "text": "The soil under the {crop} is drying out. Tap the bed to water."
    },
    {
      "id": "job-tend",
      "priority": "job",
      "text": "The {crop} could do with a bit of tending. Tap the bed."
    },
    {
      "id": "job-clear",
      "priority": "job",
      "text": "Time to clear the old {crop}. Tap the bed to make room."
    },
    {
      "id": "job-uncover",
      "priority": "job",
      "text": "The cold's passed. Tap the bed to take the fleece off the {crop}."
    },
    {
      "id": "sow",
      "priority": "job",
      "text": "There's an empty spot. Tap it to sow: the seeds in full colour suit this time of year."
    },
    {
      "id": "rest",
      "priority": "job",
      "text": "All's grand out there. Tap Next week and let it grow."
    }
  ],
  "show": {
    "showWeek": 43,
    "defaultBonus": 3,
    "bonuses": {
      "chilli": 8,
      "tomato": 6,
      "sunflower": 6,
      "sweet_pea": 5
    },
    "rosettes": [
      {
        "name": "First prize",
        "colour": "red",
        "min": 90,
        "line": "Best in show, no question."
      },
      {
        "name": "Second prize",
        "colour": "blue",
        "min": 75,
        "line": "Lovely work. Very close."
      },
      {
        "name": "Third prize",
        "colour": "yellow",
        "min": 60,
        "line": "A fine garden."
      },
      {
        "name": "Highly commended",
        "colour": "green",
        "min": 0,
        "line": "Plenty to be proud of."
      }
    ],
    "presents": [
      {
        "id": "pots",
        "meter": 70,
        "text": "Pots of flowers on the patio."
      },
      {
        "id": "gnome",
        "meter": 85,
        "text": "A gnome by the shed."
      }
    ],
    "cameosPerWeek": 2,
    "closing": "[Closing message from her brother: to come]"
  },
  "requests": [
    {
      "id": "t_sunflower",
      "who": "son",
      "speaker": "T",
      "week": 23,
      "by": 40,
      "ask": "Mum, can we grow a sunflower taller than me? Taller than Dad?",
      "note": "A sunflower taller than T",
      "plant": "sunflower",
      "stage": "Mature",
      "harvests": 0,
      "meter": 4,
      "thanks": "It's taller than me! It's even taller than Dad!"
    },
    {
      "id": "e_tomatoes",
      "who": "husband",
      "speaker": "E",
      "week": 27,
      "by": 46,
      "ask": "Any chance of tomatoes for a salad this summer?",
      "note": "Tomatoes for E's salad",
      "plant": "tomato",
      "stage": "Ready",
      "harvests": 1,
      "meter": 4,
      "thanks": "Best salad of the year. Thanks, love."
    }
  ]
}"""
