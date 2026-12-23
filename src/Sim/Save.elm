module Sim.Save exposing (decode, encode, version)

{-| Versioned JSON save. Content is not saved; it comes from `content/*.json`.
Older versions are upgraded step by step in `migrate`, so no garden is lost.

  - version 1: one moisture value; only the first bed's slots existed
  - version 2: one moisture value per place
  - version 3: per-place cover and waterlogging, weather, and the blight state
-}

import Content exposing (Content)
import Dict exposing (Dict)
import Json.Decode as D exposing (Decoder)
import Json.Encode as E
import Sim.Calendar as Calendar
import Sim.Garden as Garden
import Sim.State exposing (..)
import Sim.Weather as Weather exposing (Weather(..))


version : Int
version =
    4


encode : GameState -> String
encode s =
    E.encode 0
        (E.object
            [ ( "version", E.int version )
            , ( "week", E.int s.week )
            , ( "tick", E.int s.tick )
            , ( "rng", E.int s.rng )
            , ( "meter", E.int s.meter )
            , ( "meterDrop", E.int s.meterDrop )
            , ( "places", E.list encodePlace s.places )
            , ( "slots", E.list encodeSlot s.slots )
            , ( "tool", E.string (toolToString s.tool) )
            , ( "harvests", E.dict identity E.int s.harvests )
            , ( "finished", E.bool s.finished )
            , ( "weather", E.string (weatherToString s.weather) )
            , ( "forecast", E.string (weatherToString s.forecast) )
            , ( "past", E.list (weatherToString >> E.string) s.past )
            , ( "rainWeeks", E.int s.rainWeeks )
            , ( "mist", E.bool s.mist )
            , ( "beatsDone", E.list E.int s.beatsDone )
            , ( "presents", E.list E.string s.presents )
            , ( "rosette", maybeValue E.string s.rosette )
            , ( "bestHarvest", maybeValue (\( id, v ) -> E.list identity [ E.string id, E.int v ]) s.bestHarvest )
            , ( "lastCameo", E.list E.string s.lastCameo )
            , ( "hintsSeen", E.list E.string s.hintsSeen )
            , ( "pottering", E.bool s.pottering )
            , ( "daylight", E.int s.daylight )
            , ( "requestsOpen", E.list E.string s.requestsOpen )
            , ( "requestsMet", E.list E.string s.requestsMet )
            ]
        )


decode : Content -> String -> Result D.Error GameState
decode content raw =
    D.decodeString (D.field "version" D.int |> D.andThen (migrate content)) raw


migrate : Content -> Int -> Decoder GameState
migrate content v =
    case v of
        1 ->
            D.map (withPastBeats content << withWeather content) (decoderV1 content)

        2 ->
            D.map (withPastBeats content << withWeather content) (decoderV2 content)

        3 ->
            D.map (withPastBeats content) (decoderV4 content)

        4 ->
            decoderV4 content

        _ ->
            D.fail ("unknown save version " ++ String.fromInt v)



-- VERSION 4 (and 3, which only lacks the story and Show fields)


decoderV4 : Content -> Decoder GameState
decoderV4 content =
    D.succeed (\week tick rng meter meterDrop places slots tool harvests finished weather forecast past rainWeeks mist beatsDone presents rosette bestHarvest lastCameo hintsSeen pottering daylight requestsOpen requestsMet ->
        { content = content
        , week = week
        , tick = tick
        , rng = rng
        , meter = meter
        , meterDrop = meterDrop
        , places = places
        , slots = slots
        , tool = tool
        , harvests = harvests
        , finished = finished
        , weather = weather
        , forecast = forecast
        , past = past
        , rainWeeks = rainWeeks
        , mist = mist
        , beatsDone = beatsDone
        , presents = presents
        , rosette = rosette
        , bestHarvest = bestHarvest
        , lastCameo = lastCameo
        , hintsSeen = hintsSeen
        , pottering = pottering
        , daylight = Maybe.withDefault (Calendar.seasonFor content.seasons week).daylight daylight
        , requestsOpen = requestsOpen
        , requestsMet = requestsMet
        }
    )
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "tick" D.int)
        |> andMap (D.field "rng" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "meterDrop" D.int)
        |> andMap (D.field "places" (D.list placeDecoder |> D.andThen (exactly Garden.placeCount "places")))
        |> andMap (D.field "slots" (D.list slotDecoder |> D.andThen (exactly Garden.slotCount "slots")))
        |> andMap (D.field "tool" (D.string |> D.andThen toolDecoder))
        |> andMap (D.field "harvests" (D.dict D.int))
        |> andMap (D.field "finished" D.bool)
        |> andMap (D.field "weather" (D.string |> D.andThen weatherDecoder))
        |> andMap (D.field "forecast" (D.string |> D.andThen weatherDecoder))
        |> andMap (D.field "past" (D.list (D.string |> D.andThen weatherDecoder)))
        |> andMap (D.field "rainWeeks" D.int)
        |> andMap (D.field "mist" D.bool)
        |> andMap (optionalField "beatsDone" (D.list D.int) [])
        |> andMap (optionalField "presents" (D.list D.string) [])
        |> andMap (optionalField "rosette" (D.nullable D.string) Nothing)
        |> andMap (optionalField "bestHarvest" (D.nullable (D.map2 Tuple.pair (D.index 0 D.string) (D.index 1 D.int))) Nothing)
        |> andMap (optionalField "lastCameo" (D.list D.string) [])
        |> andMap (optionalField "hintsSeen" (D.list D.string) [])
        |> andMap (optionalField "pottering" D.bool False)
        |> andMap (optionalField "daylight" (D.map Just D.int) Nothing)
        |> andMap (optionalField "requestsOpen" (D.list D.string) [])
        |> andMap (optionalField "requestsMet" (D.list D.string) [])


{-| A field that older saves do not have.
-}
optionalField : String -> Decoder a -> a -> Decoder a
optionalField name decoder default =
    D.oneOf [ D.field name decoder, D.succeed default ]


maybeValue : (a -> E.Value) -> Maybe a -> E.Value
maybeValue encodeOne =
    Maybe.map encodeOne >> Maybe.withDefault E.null


{-| A save from before the story existed: the beats already past count as played.
-}
withPastBeats : Content -> GameState -> GameState
withPastBeats content s =
    { s | beatsDone = List.filter (\w -> w <= s.week) (List.map .week content.story) }



-- OLDER VERSIONS


{-| A state from the fields every version has. The weather is filled in
afterwards by `withWeather`, because older saves did not have any.
-}
fromParts :
    Content
    -> Int
    -> Int
    -> Int
    -> Int
    -> Int
    -> List PlaceState
    -> List Slot
    -> Tool
    -> Dict String Int
    -> Bool
    -> GameState
fromParts content week tick rng meter meterDrop places slots tool harvests finished =
    { content = content
    , week = week
    , tick = tick
    , rng = rng
    , meter = meter
    , meterDrop = meterDrop
    , places = places
    , slots = slots
    , tool = tool
    , harvests = harvests
    , finished = finished
    , weather = Sunny
    , forecast = Sunny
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
    , daylight = (Calendar.seasonFor content.seasons week).daylight
    , requestsOpen = []
    , requestsMet = []
    }


{-| Roll this week's weather and the forecast for the week after, as a new garden does.
-}
withWeather : Content -> GameState -> GameState
withWeather content s =
    let
        ( now, rng1 ) =
            Weather.roll content s.week [] s.rng

        ( next, rng2 ) =
            Weather.roll content (s.week + 1) [ now ] rng1
    in
    { s | weather = now, forecast = next, rng = rng2 }


decoderV2 : Content -> Decoder GameState
decoderV2 content =
    D.succeed (fromParts content)
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "tick" D.int)
        |> andMap (D.field "rng" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "meterDrop" D.int)
        |> andMap (D.field "moisture" (D.list D.int |> D.andThen (exactly Garden.placeCount "moisture")) |> D.map (List.map freshPlace))
        |> andMap (D.field "slots" (D.list slotDecoder |> D.andThen (exactly Garden.slotCount "slots")))
        |> andMap (D.field "tool" (D.string |> D.andThen toolDecoder))
        |> andMap (D.field "harvests" (D.dict D.int))
        |> andMap (D.field "finished" D.bool)


decoderV1 : Content -> Decoder GameState
decoderV1 content =
    D.succeed (fromParts content)
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "tick" D.int)
        |> andMap (D.field "rng" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "meterDrop" D.int)
        |> andMap (D.field "moisture" D.int |> D.map (\m -> List.repeat Garden.placeCount (freshPlace m)))
        |> andMap (D.field "slots" (D.list slotDecoder |> D.map padSlots))
        |> andMap (D.field "tool" (D.string |> D.andThen toolDecoder))
        |> andMap (D.field "harvests" (D.dict D.int))
        |> andMap (D.field "finished" D.bool)


padSlots : List Slot -> List Slot
padSlots slots =
    slots ++ List.repeat (Garden.slotCount - List.length slots) Empty


freshPlace : Int -> PlaceState
freshPlace moisture =
    { moisture = moisture, covered = False, soggyWeeks = 0, coveredSunnyWeeks = 0 }



-- PIECES


andMap : Decoder a -> Decoder (a -> b) -> Decoder b
andMap =
    D.map2 (|>)


exactly : Int -> String -> List a -> Decoder (List a)
exactly n name xs =
    if List.length xs == n then
        D.succeed xs

    else
        D.fail (name ++ " must have " ++ String.fromInt n ++ " entries")


{-| A field that older saves do not have falls back to a default.
-}
boolOr : String -> Bool -> Decoder Bool
boolOr name default =
    D.oneOf [ D.field name D.bool, D.succeed default ]


intOr : String -> Int -> Decoder Int
intOr name default =
    D.oneOf [ D.field name D.int, D.succeed default ]


placeDecoder : Decoder PlaceState
placeDecoder =
    D.succeed PlaceState
        |> andMap (D.field "moisture" D.int)
        |> andMap (D.field "covered" D.bool)
        |> andMap (D.field "soggyWeeks" D.int)
        |> andMap (D.field "coveredSunnyWeeks" D.int)


encodePlace : PlaceState -> E.Value
encodePlace p =
    E.object
        [ ( "moisture", E.int p.moisture )
        , ( "covered", E.bool p.covered )
        , ( "soggyWeeks", E.int p.soggyWeeks )
        , ( "coveredSunnyWeeks", E.int p.coveredSunnyWeeks )
        ]


encodeSlot : Slot -> E.Value
encodeSlot slot =
    case slot of
        Empty ->
            E.object [ ( "kind", E.string "empty" ) ]

        Weedy ->
            E.object [ ( "kind", E.string "weeds" ) ]

        Dead id ->
            E.object [ ( "kind", E.string "dead" ), ( "plant", E.string id ) ]

        Occupied ps ->
            E.object
                [ ( "kind", E.string "plant" )
                , ( "plant", E.string ps.plant )
                , ( "points", E.float ps.points )
                , ( "drooped", E.bool ps.drooped )
                , ( "readyWeeks", E.int ps.readyWeeks )
                , ( "outOfSeason", E.bool ps.outOfSeason )
                , ( "regrowsLeft", E.int ps.regrowsLeft )
                , ( "flattened", E.bool ps.flattened )
                , ( "blighted", E.bool ps.blighted )
                , ( "jobDone", E.bool ps.jobDone )
                , ( "weeds", E.bool ps.weeds )
                , ( "slugs", E.bool ps.slugs )
                ]


plantStateDecoder : Decoder PlantState
plantStateDecoder =
    D.succeed PlantState
        |> andMap (D.field "plant" D.string)
        |> andMap (D.field "points" D.float)
        |> andMap (D.field "drooped" D.bool)
        |> andMap (D.field "readyWeeks" D.int)
        |> andMap (D.field "outOfSeason" D.bool)
        |> andMap (intOr "regrowsLeft" 0)
        |> andMap (boolOr "flattened" False)
        |> andMap (boolOr "blighted" False)
        |> andMap (boolOr "jobDone" False)
        |> andMap (boolOr "weeds" False)
        |> andMap (boolOr "slugs" False)


slotDecoder : Decoder Slot
slotDecoder =
    D.field "kind" D.string
        |> D.andThen
            (\kind ->
                case kind of
                    "empty" ->
                        D.succeed Empty

                    "weeds" ->
                        D.succeed Weedy

                    "dead" ->
                        D.map Dead (D.field "plant" D.string)

                    "plant" ->
                        D.map Occupied plantStateDecoder

                    _ ->
                        D.fail ("unknown slot kind " ++ kind)
            )


toolToString : Tool -> String
toolToString tool =
    case tool of
        Seeds ->
            "seeds"

        Can ->
            "can"

        Hands ->
            "hands"

        Fleece ->
            "fleece"


toolDecoder : String -> Decoder Tool
toolDecoder str =
    case str of
        "seeds" ->
            D.succeed Seeds

        "can" ->
            D.succeed Can

        "hands" ->
            D.succeed Hands

        "fleece" ->
            D.succeed Fleece

        _ ->
            D.fail ("unknown tool " ++ str)


weatherToString : Weather -> String
weatherToString w =
    case w of
        Sunny ->
            "sunny"

        Drizzle ->
            "drizzle"

        HeavyRain ->
            "heavy"

        Frost ->
            "frost"

        Gale ->
            "gale"

        Snow ->
            "snow"


weatherDecoder : String -> Decoder Weather
weatherDecoder str =
    case str of
        "sunny" ->
            D.succeed Sunny

        "drizzle" ->
            D.succeed Drizzle

        "heavy" ->
            D.succeed HeavyRain

        "frost" ->
            D.succeed Frost

        "gale" ->
            D.succeed Gale

        "snow" ->
            D.succeed Snow

        _ ->
            D.fail ("unknown weather " ++ str)
