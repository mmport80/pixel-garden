module Sim.Meter exposing (change)

{-| The Garden Health meter starts low and, once it has climbed past its floor,
never drops below it again; it falls by at most
`maxDropPerWeek` in one week. Returns the new state and the change that
actually happened.
-}

import Sim.State exposing (GameState)


change : Int -> GameState -> ( GameState, Int )
change delta s =
    let
        m =
            s.content.meter
    in
    if delta >= 0 then
        let
            new =
                min m.ceiling (s.meter + delta)
        in
        ( { s | meter = new }, new - s.meter )

    else
        let
            allowed =
                max 0 (m.maxDropPerWeek - s.meterDrop)

            new =
                max (min s.meter m.floor) (s.meter + max delta (negate allowed))

            dropped =
                s.meter - new
        in
        ( { s | meter = new, meterDrop = s.meterDrop + dropped }, negate dropped )
