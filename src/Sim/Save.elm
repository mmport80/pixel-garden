module Sim.Save exposing (decode, encode, version)

{-| Versioned JSON save. Content is not saved; it comes from `content/*.json`.
Older versions are upgraded step by step in `migrate`.
-}

import Content exposing (Content)
import Json.Decode as D exposing (Decoder)
import Json.Encode as E
import Sim.State exposing (..)


version : Int
version =
    1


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
            , ( "moisture", E.int s.moisture )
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
                ]


decoderV1 : Content -> Decoder GameState
decoderV1 content =
    D.map8
        (\week tick rng meter meterDrop moisture slots ( tool, harvests, finished ) ->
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
        (D.field "week" D.int)
        (D.field "tick" D.int)
        (D.field "rng" D.int)
        (D.field "meter" D.int)
        (D.field "meterDrop" D.int)
        (D.field "moisture" D.int)
        (D.field "slots" (D.list slotDecoder))
        (D.map3 (\a b c -> ( a, b, c ))
            (D.field "tool" (D.string |> D.andThen toolDecoder))
            (D.field "harvests" (D.dict D.int))
            (D.field "finished" D.bool)
        )


slotDecoder : Decoder Slot
slotDecoder =
    D.field "kind" D.string
        |> D.andThen
            (\kind ->
                case kind of
                    "empty" ->
                        D.succeed Empty

                    "dead" ->
                        D.map Dead (D.field "plant" D.string)

                    "plant" ->
                        D.map5 PlantState
                            (D.field "plant" D.string)
                            (D.field "points" D.float)
                            (D.field "drooped" D.bool)
                            (D.field "readyWeeks" D.int)
                            (D.field "outOfSeason" D.bool)
                            |> D.map Occupied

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
