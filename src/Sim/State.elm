module Sim.State exposing
    ( Action(..)
    , DeathCause(..)
    , GameEvent(..)
    , GameState
    , Job(..)
    , PlaceState
    , PlantState
    , Slot(..)
    , Stage(..)
    , Tool(..)
    , new
    )

import Content exposing (Content)
import Dict exposing (Dict)
import Sim.Calendar as Calendar
import Sim.Garden as Garden
import Sim.Rng as Rng
import Sim.Weather as Weather exposing (Weather)


type Tool
    = Seeds
    | Can
    | Hands
    | Fleece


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
    , flattened : Bool
    , blighted : Bool
    , jobDone : Bool

    -- small needs: weeds slow growth, slugs nibble it (docs/04-core-loop.md)
    , weeds : Bool
    , slugs : Bool
    }


type Slot
    = Empty
    | Occupied PlantState
    | Dead String
      -- an empty bed spot gone to weeds in the growing season: pull them before sowing
    | Weedy


{-| One bed, the greenhouse or the windowsill.
-}
type alias PlaceState =
    { moisture : Int
    , covered : Bool
    , soggyWeeks : Int
    , coveredSunnyWeeks : Int
    }


type alias GameState =
    { content : Content
    , week : Int
    , tick : Int
    , rng : Int
    , meter : Int
    , meterDrop : Int

    -- one per place, in `Garden.placeIndex` order
    , places : List PlaceState
    , slots : List Slot
    , tool : Tool
    , harvests : Dict String Int
    , finished : Bool

    -- weather: this week's, next week's forecast, the weeks before (most recent first)
    , weather : Weather
    , forecast : Weather
    , past : List Weather

    -- rain weeks in a row, and whether blight mist is showing this week
    , rainWeeks : Int
    , mist : Bool

    -- story and Show: beats played (by week), presents given, the Show's rosette,
    -- the best harvest of the year (plant id, value), last week's visitors, hints given
    , beatsDone : List Int
    , presents : List String
    , rosette : Maybe String
    , bestHarvest : Maybe ( String, Int )
    , lastCameo : List String
    , hintsSeen : List String

    -- set by "Keep pottering" after the ending: the year runs on with no story and no Show
    , pottering : Bool

    -- jobs left this week; each job takes one hour of daylight
    , daylight : Int

    -- family requests asked and not yet met, and those met (ids)
    , requestsOpen : List String
    , requestsMet : List String
    }


{-| The job a slot needs most, in the order of docs/04-core-loop.md. -}
type Job
    = HarvestJob
    | ClearJob
    | SlugJob
    | WeedJob
    | TendJob String
    | CoverJob
    | UncoverJob
    | WaterJob
    | SowJob


type DeathCause
    = Thirst
    | GoneOver
    | Frosted
    | Blighted
    | Rotted


type Action
    = SelectTool Tool
    | TapSlot Int
    | Sow Int String
    | KeepPottering
      -- the second-pass loop: do a slot's job (one hour of daylight), or end the week
    | Tend Int
    | EndWeek


type GameEvent
    = WeekStarted Int
    | PlantSown Int String
    | PlantSprouted Int String
    | PlantDrooped Int String
    | PlantDied Int String DeathCause
    | PlantFlattened Int String
    | JobDone Int String
    | PlantBlighted Int String
    | MistRose
    | CropHarvested Int String Int
    | NotReadyYet Int String Int
    | NothingToPick Int
    | NoDaylight
    | RequestAsked String
    | RequestMet String
    | NothingToDo Int
    | Weeded Int String
    | SlugsPicked Int String
    | SlotCleared Int
    | BedWatered
    | BedCovered Int Bool
    | MeterChanged Int
    | BeatPlayed Int
    | CameoVisited String String
    | HintGiven String
    | PresentGiven String
    | CakeOut
    | ShowJudged String String
    | YearEnded


new : Content -> Int -> Int -> GameState
new content seed startWeek =
    let
        rng0 =
            Rng.fromSeed seed

        ( now, rng1 ) =
            Weather.roll content startWeek [] rng0

        ( next, rng2 ) =
            Weather.roll content (startWeek + 1) [ now ] rng1
    in
    { content = content
    , week = startWeek
    , tick = 0
    , rng = rng2
    , meter = content.meter.start
    , meterDrop = 0
    , places = List.repeat Garden.placeCount (freshPlace content.rules.startMoisture)
    , slots = List.repeat Garden.slotCount Empty
    , tool = Seeds
    , harvests = Dict.empty
    , finished = False
    , weather = now
    , forecast = next
    , past = []
    , rainWeeks = 0
    , mist = False
    , beatsDone = []
    , presents = []
    , rosette = Nothing
    , bestHarvest = Nothing
    , lastCameo = []
    , hintsSeen = []
    , pottering = False
    , daylight = (Calendar.seasonFor content.seasons startWeek).daylight
    , requestsOpen = []
    , requestsMet = []
    }


freshPlace : Int -> PlaceState
freshPlace moisture =
    { moisture = moisture, covered = False, soggyWeeks = 0, coveredSunnyWeeks = 0 }
