module Sim.State exposing
    ( Action(..)
    , DeathCause(..)
    , GameEvent(..)
    , GameState
    , PlantState
    , Slot(..)
    , Stage(..)
    , Tool(..)
    , new
    )

import Content exposing (Content)
import Dict exposing (Dict)
import Sim.Garden as Garden
import Sim.Rng as Rng


type Tool
    = Seeds
    | Can
    | Hands


type Stage
    = Seed
    | Sprout
    | Growing
    | Mature
    | Ready


type alias PlantState =
    { plant : String
    , points : Float
    , drooped : Bool
    , readyWeeks : Int
    , outOfSeason : Bool
    , regrowsLeft : Int
    }


type Slot
    = Empty
    | Occupied PlantState
    | Dead String


type alias GameState =
    { content : Content
    , week : Int
    , tick : Int
    , rng : Int
    , meter : Int
    , meterDrop : Int

    -- one value per place, in `Garden.placeIndex` order
    , moisture : List Int
    , slots : List Slot
    , tool : Tool
    , harvests : Dict String Int
    , finished : Bool
    }


type DeathCause
    = Thirst
    | GoneOver


type Action
    = SelectTool Tool
    | TapSlot Int
    | Sow Int String


type GameEvent
    = WeekStarted Int
    | PlantSown Int String
    | PlantSprouted Int String
    | PlantDrooped Int String
    | PlantDied Int String DeathCause
    | CropHarvested Int String Int
    | SlotCleared Int
    | BedWatered
    | MeterChanged Int
    | YearEnded


new : Content -> Int -> Int -> GameState
new content seed startWeek =
    { content = content
    , week = startWeek
    , tick = 0
    , rng = Rng.fromSeed seed
    , meter = content.meter.start
    , meterDrop = 0
    , moisture = List.repeat Garden.placeCount content.rules.startMoisture
    , slots = List.repeat Garden.slotCount Empty
    , tool = Seeds
    , harvests = Dict.empty
    , finished = False
    }
