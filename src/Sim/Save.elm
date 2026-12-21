module Sim.Save exposing (decode, encode, version)

{-| Versioned JSON save. Content is not saved; it comes from `content/*.json`.
Older versions are upgraded step by step in `migrate`, so no garden is lost.
-}

import Content exposing (Content)
import Json.Decode as D exposing (Decoder)
import Json.Encode as E
import Sim.Garden as Garden
import Sim.State exposing (..)


version : Int
version =
    2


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
            , ( "moisture", E.list E.int s.moisture )
            , ( "slots", E.list encodeSlot s.slots )
            , ( "tool", E.string (toolToString s.tool) )
            , ( "harvests", E.dict identity E.int s.harvests )
            , ( "finished", E.bool s.finished )
            ]
        )


decode : Content -> String -> Result D.Error GameState
decode content raw =
    D.decodeString (D.field "version" D.int |> D.andThen (migrate content)) raw


migrate : Content -> Int -> Decoder GameState
migrate content v =
    case v of
        1 ->
            decoderV1 content

        2 ->
            decoderV2 content

        _ ->
            D.fail ("unknown save version " ++ String.fromInt v)


encodeSlot : Slot -> E.Value
encodeSlot slot =
    case slot of
        Empty ->
            E.object [ ( "kind", E.string "empty" ) ]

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
                ]



-- VERSION 2


decoderV2 : Content -> Decoder GameState
decoderV2 content =
    D.succeed (\week tick rng meter meterDrop moisture slots tool harvests finished ->
        { content = content
        , week = week
        , tick = tick
        , rng = rng
        , meter = meter
        , meterDrop = meterDrop
        , moisture = moisture
        , slots = slots
        , tool = tool
        , harvests = harvests
        , finished = finished
        }
    )
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "tick" D.int)
        |> andMap (D.field "rng" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "meterDrop" D.int)
        |> andMap (D.field "moisture" (D.list D.int |> D.andThen (exactly Garden.placeCount "moisture")))
        |> andMap (D.field "slots" (D.list slotDecoderV2 |> D.andThen (exactly Garden.slotCount "slots")))
        |> andMap (D.field "tool" (D.string |> D.andThen toolDecoder))
        |> andMap (D.field "harvests" (D.dict D.int))
        |> andMap (D.field "finished" D.bool)


slotDecoderV2 : Decoder Slot
slotDecoderV2 =
    slotDecoder (plantStateDecoder (D.field "regrowsLeft" D.int))



-- VERSION 1: one moisture value, and only the first bed's three slots existed


decoderV1 : Content -> Decoder GameState
decoderV1 content =
    D.succeed (\week tick rng meter meterDrop moisture slots tool harvests finished ->
        { content = content
        , week = week
        , tick = tick
        , rng = rng
        , meter = meter
        , meterDrop = meterDrop
        , moisture = List.repeat Garden.placeCount moisture
        , slots = slots ++ List.repeat (Garden.slotCount - List.length slots) Empty
        , tool = tool
        , harvests = harvests
        , finished = finished
        }
    )
        |> andMap (D.field "week" D.int)
        |> andMap (D.field "tick" D.int)
        |> andMap (D.field "rng" D.int)
        |> andMap (D.field "meter" D.int)
        |> andMap (D.field "meterDrop" D.int)
        |> andMap (D.field "moisture" D.int)
        |> andMap (D.field "slots" (D.list slotDecoderV1))
        |> andMap (D.field "tool" (D.string |> D.andThen toolDecoder))
        |> andMap (D.field "harvests" (D.dict D.int))
        |> andMap (D.field "finished" D.bool)


slotDecoderV1 : Decoder Slot
slotDecoderV1 =
    -- version 1 had no regrowing plants
    slotDecoder (plantStateDecoder (D.succeed 0))



-- SHARED


andMap : Decoder a -> Decoder (a -> b) -> Decoder b
andMap =
    D.map2 (|>)


exactly : Int -> String -> List a -> Decoder (List a)
exactly n name xs =
    if List.length xs == n then
        D.succeed xs

    else
        D.fail (name ++ " must have " ++ String.fromInt n ++ " entries")


{-| The plant fields shared by every version; each version supplies its own
`regrowsLeft` decoder.
-}
plantStateDecoder : Decoder Int -> Decoder PlantState
plantStateDecoder regrowsDecoder =
    D.succeed PlantState
        |> andMap (D.field "plant" D.string)
        |> andMap (D.field "points" D.float)
        |> andMap (D.field "drooped" D.bool)
        |> andMap (D.field "readyWeeks" D.int)
        |> andMap (D.field "outOfSeason" D.bool)
        |> andMap regrowsDecoder


slotDecoder : Decoder PlantState -> Decoder Slot
slotDecoder plantDecoder =
    D.field "kind" D.string
        |> D.andThen
            (\kind ->
                case kind of
                    "empty" ->
                        D.succeed Empty

                    "dead" ->
                        D.map Dead (D.field "plant" D.string)

                    "plant" ->
                        D.map Occupied plantDecoder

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


toolDecoder : String -> Decoder Tool
toolDecoder str =
    case str of
        "seeds" ->
            D.succeed Seeds

        "can" ->
            D.succeed Can

        "hands" ->
            D.succeed Hands

        _ ->
            D.fail ("unknown tool " ++ str)
