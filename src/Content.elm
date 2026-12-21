module Content exposing
    ( Content
    , Meter
    , Palette
    , Plant
    , Rules
    , Season
    , Weights
    , decoder
    , defaultPalette
    , paletteFor
    , plantById
    , weightsFor
    )

{-| Tunable numbers, decoded from `content/*.json` at start-up.
A bad file fails loudly here, never mid-game.
-}

import Color exposing (Color)
import Dict exposing (Dict)
import Json.Decode as D exposing (Decoder)


type alias Plant =
    { id : String
    , name : String
    , tender : Bool
    , tall : Bool
    , blightProne : Bool
    , frostProof : Bool
    , rotProof : Bool
    , sowSeasons : List String
    , stageWeeks : List Float
    , waterNeed : Int
    , harvestMeter : Int
    , regrowPicks : Int
    , regrowPoints : Float
    , neverOver : Bool
    , colour : Color
    }


type alias Season =
    { id : String
    , name : String
    , firstWeek : Int
    , lastWeek : Int
    , ticksPerWeek : Int
    , growth : Float
    }


{-| Weather weights for one season, in percent.
-}
type alias Weights =
    { sunny : Int
    , drizzle : Int
    , heavy : Int
    , frost : Int
    , gale : Int
    , snow : Int
    }


{-| Colours for one season. The art side may replace these with sprite ramps later.
-}
type alias Palette =
    { sky : Color
    , ground : Color
    , soil : Color
    , path : Color
    , foliage : Color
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
    , flattened : Int
    }


type alias Rules =
    { startMoisture : Int
    , maxMoisture : Int
    , goneOverWeeks : Int
    , outOfSeasonModifier : Float
    , summerEvaporation : Int
    , lastWeek : Int
    , greenhouseGrowthBonus : Float
    , greenhouseMinGrowth : Float
    , greenhouseMaxGrowth : Float
    , greenhouseMaxWater : Int
    , greenhouseDrop : Int
    , windowsillGrowth : Float
    , windowsillDrop : Int
    , drizzleWater : Int
    , heavyRainWater : Int
    , snowWater : Int
    , sunnyExtraDrop : Int
    , lastFrostWeek : Int
    , noGaleWeek : Int
    , hardyFrostChance : Float
    , flattenChance : Float
    , coverGrowth : Float
    , coverSunnyWeeks : Int
    , coverSunnyDrop : Int
    , soggyWeeksToRot : Int
    , rotChance : Float
    , blightRainWeeks : Int
    , blightChance : Float
    , greenhouseBlightChance : Float
    }


type alias Content =
    { plants : List Plant
    , seasons : List Season
    , meter : Meter
    , rules : Rules
    , palettes : Dict String Palette
    , weather : Dict String Weights
    }


plantById : String -> Content -> Maybe Plant
plantById id content =
    List.filter (\p -> p.id == id) content.plants |> List.head


{-| The palette for a season, or a plain grey one if the file has no entry.
-}
paletteFor : String -> Content -> Palette
paletteFor seasonId content =
    Dict.get seasonId content.palettes |> Maybe.withDefault defaultPalette


{-| The weather weights for a season. An unknown season is always sunny.
-}
weightsFor : String -> Content -> Weights
weightsFor seasonId content =
    Dict.get seasonId content.weather
        |> Maybe.withDefault { sunny = 100, drizzle = 0, heavy = 0, frost = 0, gale = 0, snow = 0 }


defaultPalette : Palette
defaultPalette =
    { sky = Color.rgb255 0x9A 0xA8 0xA0
    , ground = Color.rgb255 0x5E 0x8C 0x4A
    , soil = Color.rgb255 0x4A 0x34 0x28
    , path = Color.rgb255 0x8A 0x84 0x78
    , foliage = Color.rgb255 0x3C 0x9A 0x3C
    }


decoder : Decoder Content
decoder =
    D.succeed Content
        |> andMap (D.field "plants" (D.list plantDecoder))
        |> andMap (D.field "seasons" (D.list seasonDecoder |> D.andThen nonEmpty))
        |> andMap (D.field "meter" meterDecoder)
        |> andMap (D.field "rules" rulesDecoder)
        |> andMap (D.field "palettes" (D.dict paletteDecoder))
        |> andMap (D.field "weather" (D.dict weightsDecoder))


andMap : Decoder a -> Decoder (a -> b) -> Decoder b
andMap =
    D.map2 (|>)


nonEmpty : List a -> Decoder (List a)
nonEmpty xs =
    if List.isEmpty xs then
        D.fail "expected a non-empty list"

    else
        D.succeed xs


plantDecoder : Decoder Plant
plantDecoder =
    D.succeed Plant
        |> andMap (D.field "id" D.string)
        |> andMap (D.field "name" D.string)
        |> andMap (D.field "tender" D.bool)
        |> andMap (D.field "tall" D.bool)
        |> andMap (D.field "blightProne" D.bool)
        |> andMap (D.field "frostProof" D.bool)
        |> andMap (D.field "rotProof" D.bool)
        |> andMap (D.field "sowSeasons" (D.list D.string))
        |> andMap (D.field "stageWeeks" (D.list D.float |> D.andThen fourStages))
        |> andMap (D.field "waterNeed" D.int)
        |> andMap (D.field "harvestMeter" D.int)
        |> andMap (D.field "regrowPicks" D.int)
        |> andMap (D.field "regrowPoints" D.float)
        |> andMap (D.field "neverOver" D.bool)
        |> andMap (D.field "colour" colourDecoder)


fourStages : List Float -> Decoder (List Float)
fourStages xs =
    if List.length xs == 4 then
        D.succeed xs

    else
        D.fail "stageWeeks must have exactly 4 numbers"


seasonDecoder : Decoder Season
seasonDecoder =
    D.succeed Season
        |> andMap (D.field "id" D.string)
        |> andMap (D.field "name" D.string)
        |> andMap (D.field "firstWeek" D.int)
        |> andMap (D.field "lastWeek" D.int)
        |> andMap (D.field "ticksPerWeek" D.int)
        |> andMap (D.field "growth" D.float)


weightsDecoder : Decoder Weights
weightsDecoder =
    D.succeed Weights
        |> andMap (D.field "sunny" D.int)
        |> andMap (D.field "drizzle" D.int)
        |> andMap (D.field "heavy" D.int)
        |> andMap (D.field "frost" D.int)
        |> andMap (D.field "gale" D.int)
        |> andMap (D.field "snow" D.int)


paletteDecoder : Decoder Palette
paletteDecoder =
    D.succeed Palette
        |> andMap (D.field "sky" colourDecoder)
        |> andMap (D.field "ground" colourDecoder)
        |> andMap (D.field "soil" colourDecoder)
        |> andMap (D.field "path" colourDecoder)
        |> andMap (D.field "foliage" colourDecoder)


meterDecoder : Decoder Meter
meterDecoder =
    D.succeed Meter
        |> andMap (D.field "start" D.int)
        |> andMap (D.field "floor" D.int)
        |> andMap (D.field "ceiling" D.int)
        |> andMap (D.field "maxDropPerWeek" D.int)
        |> andMap (D.field "sprout" D.int)
        |> andMap (D.field "firstHarvestBonus" D.int)
        |> andMap (D.field "thirsty" D.int)
        |> andMap (D.field "plantDied" D.int)
        |> andMap (D.field "flattened" D.int)


rulesDecoder : Decoder Rules
rulesDecoder =
    D.succeed Rules
        |> andMap (D.field "startMoisture" D.int)
        |> andMap (D.field "maxMoisture" D.int)
        |> andMap (D.field "goneOverWeeks" D.int)
        |> andMap (D.field "outOfSeasonModifier" D.float)
        |> andMap (D.field "summerEvaporation" D.int)
        |> andMap (D.field "lastWeek" D.int)
        |> andMap (D.field "greenhouseGrowthBonus" D.float)
        |> andMap (D.field "greenhouseMinGrowth" D.float)
        |> andMap (D.field "greenhouseMaxGrowth" D.float)
        |> andMap (D.field "greenhouseMaxWater" D.int)
        |> andMap (D.field "greenhouseDrop" D.int)
        |> andMap (D.field "windowsillGrowth" D.float)
        |> andMap (D.field "windowsillDrop" D.int)
        |> andMap (D.field "drizzleWater" D.int)
        |> andMap (D.field "heavyRainWater" D.int)
        |> andMap (D.field "snowWater" D.int)
        |> andMap (D.field "sunnyExtraDrop" D.int)
        |> andMap (D.field "lastFrostWeek" D.int)
        |> andMap (D.field "noGaleWeek" D.int)
        |> andMap (D.field "hardyFrostChance" D.float)
        |> andMap (D.field "flattenChance" D.float)
        |> andMap (D.field "coverGrowth" D.float)
        |> andMap (D.field "coverSunnyWeeks" D.int)
        |> andMap (D.field "coverSunnyDrop" D.int)
        |> andMap (D.field "soggyWeeksToRot" D.int)
        |> andMap (D.field "rotChance" D.float)
        |> andMap (D.field "blightRainWeeks" D.int)
        |> andMap (D.field "blightChance" D.float)
        |> andMap (D.field "greenhouseBlightChance" D.float)


colourDecoder : Decoder Color
colourDecoder =
    D.string
        |> D.andThen
            (\s ->
                case hexColour s of
                    Just c ->
                        D.succeed c

                    Nothing ->
                        D.fail ("expected a colour like #7FBF5A, got " ++ s)
            )


{-| `#RRGGBB`, either case.
-}
hexColour : String -> Maybe Color
hexColour str =
    if String.length str == 7 && String.startsWith "#" str then
        let
            digits =
                String.dropLeft 1 (String.toLower str)
        in
        Maybe.map3 (\r g b -> Color.rgb255 r g b)
            (hexByte (String.slice 0 2 digits))
            (hexByte (String.slice 2 4 digits))
            (hexByte (String.slice 4 6 digits))

    else
        Nothing


hexByte : String -> Maybe Int
hexByte pair =
    case String.toList pair of
        [ hi, lo ] ->
            Maybe.map2 (\h l -> h * 16 + l) (hexDigit hi) (hexDigit lo)

        _ ->
            Nothing


hexDigit : Char -> Maybe Int
hexDigit c =
    "0123456789abcdef"
        |> String.indexes (String.fromChar c)
        |> List.head
