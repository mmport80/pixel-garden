module Sim.Weather exposing (Weather(..), isChilly, isWet, label, roll)

{-| Weather is rolled a week ahead, from the season's table, with the fixed
rules from the mechanics doc: no frost after the last frost week, no gale in
Show week, a dry, still evening for the birthday party in the last week, and
never three frosts or three gales in a row.
-}

import Content exposing (Content, Weights)
import Sim.Calendar as Calendar
import Sim.Rng as Rng


type Weather
    = Sunny
    | Drizzle
    | HeavyRain
    | Frost
    | Gale
    | Snow


{-| The short words shown in the forecast.
-}
label : Weather -> String
label w =
    case w of
        Sunny ->
            "sunny"

        Drizzle ->
            "drizzle"

        HeavyRain ->
            "heavy rain"

        Frost ->
            "frost due"

        Gale ->
            "gale due"

        Snow ->
            "snow due"


{-| Frost or snow: the cold weather that kills tender plants outdoors.
-}
isChilly : Weather -> Bool
isChilly w =
    w == Frost || w == Snow


{-| Rain that adds to the soil. Snow counts too.
-}
isWet : Weather -> Bool
isWet w =
    w == Drizzle || w == HeavyRain || w == Snow


{-| Roll the weather for `week`. `recent` is the last weeks' weather, most
recent first. Returns the weather and the new random state.
-}
roll : Content -> Int -> List Weather -> Int -> ( Weather, Int )
roll content week recent rng =
    attempt 20 content week recent rng


attempt : Int -> Content -> Int -> List Weather -> Int -> ( Weather, Int )
attempt tries content week recent rng =
    let
        ( f, rng2 ) =
            Rng.float rng

        candidate =
            pick (weightsFor content week) f
    in
    if allowed content week recent candidate then
        ( candidate, rng2 )

    else if tries <= 1 then
        -- unreachable in practice: the table always has a sunny share
        ( Sunny, rng2 )

    else
        attempt (tries - 1) content week recent rng2


weightsFor : Content -> Int -> Weights
weightsFor content week =
    Content.weightsFor (Calendar.seasonFor content.seasons week).id content


allowed : Content -> Int -> List Weather -> Weather -> Bool
allowed content week recent w =
    let
        rules =
            content.rules

        streakOf x =
            case recent of
                a :: b :: _ ->
                    a == x && b == x

                _ ->
                    False
    in
    if week == rules.lastWeek then
        -- the birthday party: dry and still
        w == Sunny

    else
        case w of
            Frost ->
                week <= rules.lastFrostWeek && not (streakOf Frost)

            Gale ->
                week /= rules.noGaleWeek && not (streakOf Gale)

            _ ->
                True


{-| Choose by weight. `f` is in [0, 1).
-}
pick : Weights -> Float -> Weather
pick ws f =
    let
        total =
            ws.sunny + ws.drizzle + ws.heavy + ws.frost + ws.gale + ws.snow

        target =
            f * toFloat total

        bands =
            [ ( ws.sunny, Sunny )
            , ( ws.drizzle, Drizzle )
            , ( ws.heavy, HeavyRain )
            , ( ws.frost, Frost )
            , ( ws.gale, Gale )
            , ( ws.snow, Snow )
            ]
    in
    chooseBand target 0 bands


chooseBand : Float -> Int -> List ( Int, Weather ) -> Weather
chooseBand target acc bands =
    case bands of
        [] ->
            Sunny

        ( w, kind ) :: rest ->
            if target < toFloat (acc + w) then
                kind

            else
                chooseBand target (acc + w) rest
