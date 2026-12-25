module Content exposing
    ( Content
    , Meter
    , Palette
    , Plant
    , Rules
    , Season
    , Weights
    , Beat
    , Cameo
    , CameoLine
    , Hint
    , Present
    , Request
    , Rosette
    , ShowRules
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
    , job : Maybe String

    -- slugs come for it after wet weeks (seedlings of any crop are at risk too)
    , slugProne : Bool

    -- the label in the seed picker, when the name is too long for it
    , short : String

    -- how it is gathered: "pick" for crops, "cut" or "deadhead" for flowers
    , pick : String

    -- bulbs flower by the calendar, not by care: at least Mature from week matureBy
    -- and Ready from week readyBy, however the year went
    , matureBy : Maybe Int
    , readyBy : Maybe Int

    -- weeks a ripe crop waits to be picked before it goes over; rules.goneOverWeeks if unset
    , keepsWeeks : Maybe Int
    }


type alias Season =
    { id : String
    , name : String
    , firstWeek : Int
    , lastWeek : Int
    , ticksPerWeek : Int
    , growth : Float

    -- whether the greenhouse and windowsill dry out this season (not in the cold months)
    , indoorDrying : Bool

    -- jobs she can do in a week (docs/04-core-loop.md)
    , daylight : Int

    -- the music track for the season, a name in js/songs.js
    , music : String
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

    -- the meter can reach this much more each week, so 100 comes late in the year
    , risePerWeek : Float
    , sprout : Int
    , firstHarvestBonus : Int
    , thirsty : Int
    , plantDied : Int
    , flattened : Int
    , weeded : Int
    , slugsPicked : Int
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

    -- small needs between sowing and harvest (docs/04-core-loop.md)
    , weedChance : Float
    , emptyWeedChance : Float
    , weedMinGrowth : Float
    , weedGrowth : Float
    , slugChance : Float
    , slugBite : Float
    }


{-| One dated story beat: a short scene, a meter reward and a scrapbook caption.
-}
type alias Beat =
    { week : Int
    , caption : String
    , meter : Int
    , lines : List ( String, String )

    -- a tune played over the music when the beat plays, such as the birthday song
    , cue : String
    }


{-| A family member or neighbour who drops in with a line.
-}
type alias Cameo =
    { id : String
    , name : String
    , chance : Int
    , meter : Int
    , lines : List CameoLine
    }


{-| A cameo line, said only from week `from` to week `to`. In cameos.json a line is
a plain string (any week) or { "text", "from", "to" } with either bound optional.
-}
type alias CameoLine =
    { text : String
    , from : Int
    , to : Int
    }


{-| A gardener's tip. Urgent and high hints are picked in that order.
-}
type alias Hint =
    { id : String
    , priority : String
    , text : String
    }


type alias Rosette =
    { name : String
    , colour : String
    , min : Int
    , line : String
    }


type alias Present =
    { id : String
    , meter : Int
    , text : String
    }


{-| The Garden Show and the presents that depend on the meter.
-}
type alias ShowRules =
    { showWeek : Int
    , defaultBonus : Int
    , bonuses : Dict String Int
    , rosettes : List Rosette
    , presents : List Present
    , cameosPerWeek : Int
    }


type alias Content =
    { plants : List Plant
    , seasons : List Season
    , meter : Meter
    , rules : Rules
    , palettes : Dict String Palette
    , weather : Dict String Weights
    , story : List Beat
    , cameos : List Cameo
    , hints : List Hint
    , show : ShowRules
    , requests : List Request
    }


{-| Something the family asks her to grow (docs/04-core-loop.md). It is met when a
plant of that crop reaches the stage, or when she has picked that many. Missing it
costs nothing.
-}
type alias Request =
    { id : String
    , who : String
    , speaker : String
    , week : Int
    , by : Int
    , ask : String
    , note : String
    , plant : String
    , stage : String
    , harvests : Int
    , meter : Int
    , thanks : String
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
        |> andMap (D.field "story" (D.list beatDecoder))
        |> andMap (D.field "cameos" (D.list cameoDecoder))
        |> andMap (D.field "hints" (D.list hintDecoder))
        |> andMap (D.field "show" showDecoder)
        |> andMap (fieldOr "requests" (D.list requestDecoder) [])


requestDecoder : Decoder Request
requestDecoder =
    D.succeed Request
        |> andMap (D.field "id" D.string)
        |> andMap (D.field "who" D.string)
        |> andMap (D.field "speaker" D.string)
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "by" D.int)
        |> andMap (D.field "ask" D.string)
        |> andMap (D.field "note" D.string)
        |> andMap (D.field "plant" D.string)
        |> andMap (D.field "stage" D.string)
        |> andMap (D.field "harvests" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "thanks" D.string)


beatDecoder : Decoder Beat
beatDecoder =
    D.succeed Beat
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "caption" D.string)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "lines" (D.list (D.map2 Tuple.pair (D.index 0 D.string) (D.index 1 D.string))))
        |> andMap (fieldOr "cue" D.string "")


cameoDecoder : Decoder Cameo
cameoDecoder =
    D.succeed Cameo
        |> andMap (D.field "id" D.string)
        |> andMap (D.field "name" D.string)
        |> andMap (D.field "chance" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "lines" (D.list cameoLineDecoder))


cameoLineDecoder : Decoder CameoLine
cameoLineDecoder =
    D.oneOf
        [ D.map (\text -> CameoLine text 1 99) D.string
        , D.map3 CameoLine
            (D.field "text" D.string)
            (fieldOr "from" D.int 1)
            (fieldOr "to" D.int 99)
        ]


hintDecoder : Decoder Hint
hintDecoder =
    D.map3 Hint
        (D.field "id" D.string)
        (D.field "priority" D.string)
        (D.field "text" D.string)


showDecoder : Decoder ShowRules
showDecoder =
    D.succeed ShowRules
        |> andMap (D.field "showWeek" D.int)
        |> andMap (D.field "defaultBonus" D.int)
        |> andMap (D.field "bonuses" (D.dict D.int))
        |> andMap (D.field "rosettes" (D.list rosetteDecoder))
        |> andMap (D.field "presents" (D.list presentDecoder))
        |> andMap (D.field "cameosPerWeek" D.int)


rosetteDecoder : Decoder Rosette
rosetteDecoder =
    D.map4 Rosette
        (D.field "name" D.string)
        (D.field "colour" D.string)
        (D.field "min" D.int)
        (D.field "line" D.string)


presentDecoder : Decoder Present
presentDecoder =
    D.map3 Present
        (D.field "id" D.string)
        (D.field "meter" D.int)
        (D.field "text" D.string)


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
        |> andMap (D.maybe (D.field "job" D.string))
        |> andMap (fieldOr "slugProne" D.bool False)
        |> andMap (D.oneOf [ D.field "short" D.string, D.field "name" D.string ])
        |> andMap (fieldOr "pick" D.string "pick")
        |> andMap (D.maybe (D.field "matureBy" D.int))
        |> andMap (D.maybe (D.field "readyBy" D.int))
        |> andMap (D.maybe (D.field "keepsWeeks" D.int))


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
        |> andMap (D.oneOf [ D.field "indoorDrying" D.bool, D.succeed True ])
        |> andMap (D.oneOf [ D.field "daylight" D.int, D.succeed 5 ])
        |> andMap (fieldOr "music" D.string "")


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
        |> andMap (fieldOr "risePerWeek" D.float 100)
        |> andMap (D.field "sprout" D.int)
        |> andMap (D.field "firstHarvestBonus" D.int)
        |> andMap (D.field "thirsty" D.int)
        |> andMap (D.field "plantDied" D.int)
        |> andMap (D.field "flattened" D.int)
        |> andMap (fieldOr "weeded" D.int 0)
        |> andMap (fieldOr "slugsPicked" D.int 0)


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
        |> andMap (fieldOr "weedChance" D.float 0)
        |> andMap (fieldOr "emptyWeedChance" D.float 0)
        |> andMap (fieldOr "weedMinGrowth" D.float 0.6)
        |> andMap (fieldOr "weedGrowth" D.float 0.5)
        |> andMap (fieldOr "slugChance" D.float 0)
        |> andMap (fieldOr "slugBite" D.float 0.5)


{-| A field added after the first content files; older files and test fixtures go without. -}
fieldOr : String -> Decoder a -> a -> Decoder a
fieldOr name dec default =
    D.oneOf [ D.field name dec, D.succeed default ]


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
