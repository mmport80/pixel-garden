module Content exposing
    ( Content
    , Meter
    , Plant
    , Rules
    , Season
    , decoder
    , plantById
    )

{-| Tunable numbers, decoded from `content/*.json` at start-up.
A bad file fails loudly here, never mid-game.
-}

import Json.Decode as D exposing (Decoder)


type alias Plant =
    { id : String
    , name : String
    , tender : Bool
    , sowSeasons : List String
    , stageWeeks : List Float
    , waterNeed : Int
    , harvestMeter : Int
    }


type alias Season =
    { id : String
    , name : String
    , firstWeek : Int
    , lastWeek : Int
    , ticksPerWeek : Int
    , growth : Float
    }


type alias Meter =
    { start : Int
    , floor : Int
    , ceiling : Int
    , maxDropPerWeek : Int
    , sprout : Int
    , firstHarvestBonus : Int
    , thirsty : Int
    , plantDied : Int
    }


type alias Rules =
    { startMoisture : Int
    , maxMoisture : Int
    , bedSlots : Int
    , goneOverWeeks : Int
    , outOfSeasonModifier : Float
    , summerEvaporation : Int
    , lastWeek : Int
    }


type alias Content =
    { plants : List Plant
    , seasons : List Season
    , meter : Meter
    , rules : Rules
    }


plantById : String -> Content -> Maybe Plant
plantById id content =
    List.filter (\p -> p.id == id) content.plants |> List.head


decoder : Decoder Content
decoder =
    D.map4 Content
        (D.field "plants" (D.list plantDecoder))
        (D.field "seasons" (D.list seasonDecoder |> D.andThen nonEmpty))
        (D.field "meter" meterDecoder)
        (D.field "rules" rulesDecoder)


nonEmpty : List a -> Decoder (List a)
nonEmpty xs =
    if List.isEmpty xs then
        D.fail "expected a non-empty list"

    else
        D.succeed xs


plantDecoder : Decoder Plant
plantDecoder =
    D.map7 Plant
        (D.field "id" D.string)
        (D.field "name" D.string)
        (D.field "tender" D.bool)
        (D.field "sowSeasons" (D.list D.string))
        (D.field "stageWeeks" (D.list D.float |> D.andThen fourStages))
        (D.field "waterPerDay" D.int)
        (D.at [ "harvest", "meter" ] D.int)


fourStages : List Float -> Decoder (List Float)
fourStages xs =
    if List.length xs == 4 then
        D.succeed xs

    else
        D.fail "stageWeeks must have exactly 4 numbers"


seasonDecoder : Decoder Season
seasonDecoder =
    D.map6 Season
        (D.field "id" D.string)
        (D.field "name" D.string)
        (D.field "firstWeek" D.int)
        (D.field "lastWeek" D.int)
        (D.field "ticksPerWeek" D.int)
        (D.field "growth" D.float)


meterDecoder : Decoder Meter
meterDecoder =
    D.map8 Meter
        (D.field "start" D.int)
        (D.field "floor" D.int)
        (D.field "ceiling" D.int)
        (D.field "maxDropPerWeek" D.int)
        (D.field "sprout" D.int)
        (D.field "firstHarvestBonus" D.int)
        (D.field "thirsty" D.int)
        (D.field "plantDied" D.int)


rulesDecoder : Decoder Rules
rulesDecoder =
    D.map7 Rules
        (D.field "startMoisture" D.int)
        (D.field "maxMoisture" D.int)
        (D.field "bedSlots" D.int)
        (D.field "goneOverWeeks" D.int)
        (D.field "outOfSeasonModifier" D.float)
        (D.field "summerEvaporation" D.int)
        (D.field "lastWeek" D.int)
