module Sim.Rng exposing (float, fromSeed, next)

{-| A tiny xorshift32 generator. The whole state is one Int, so it can be
saved and restored exactly (elm/random's Seed is opaque and can't be).
-}

import Bitwise


fromSeed : Int -> Int
fromSeed n =
    case Bitwise.shiftRightZfBy 0 n of
        0 ->
            1

        x ->
            x


next : Int -> Int
next x =
    let
        a =
            Bitwise.xor x (Bitwise.shiftLeftBy 13 x)

        b =
            Bitwise.xor a (Bitwise.shiftRightZfBy 17 a)

        c =
            Bitwise.xor b (Bitwise.shiftLeftBy 5 b)
    in
    Bitwise.shiftRightZfBy 0 c


{-| A float in [0, 1) and the next state.
-}
float : Int -> ( Float, Int )
float state =
    let
        s =
            next state
    in
    ( toFloat s / 4294967296, s )
