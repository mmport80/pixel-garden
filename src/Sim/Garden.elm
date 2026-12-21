module Sim.Garden exposing (Place(..), placeCount, placeFromIndex, placeIndex, placeOf, slotCount)

{-| The fixed layout of the garden: which slots belong to which bed, the
greenhouse or the windowsill. Each place keeps its own moisture.

Slots 0 to 14 are the five outdoor beds (three each), 15 to 18 are the
greenhouse, and 19 to 21 are the windowsill.
-}


type Place
    = Bed Int
    | Greenhouse
    | Windowsill


slotCount : Int
slotCount =
    22


{-| Five beds, the greenhouse and the windowsill.
-}
placeCount : Int
placeCount =
    7


placeOf : Int -> Place
placeOf i =
    if i < 15 then
        Bed (i // 3)

    else if i < 19 then
        Greenhouse

    else
        Windowsill


{-| Position of a place in the moisture list.
-}
placeIndex : Place -> Int
placeIndex place =
    case place of
        Bed n ->
            n

        Greenhouse ->
            5

        Windowsill ->
            6


placeFromIndex : Int -> Place
placeFromIndex j =
    if j < 5 then
        Bed j

    else if j == 5 then
        Greenhouse

    else
        Windowsill
