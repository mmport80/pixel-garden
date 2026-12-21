module Ui.Layout exposing
    ( Rect
    , canvasH
    , canvasW
    , hit
    , scaleFor
    , slotRect
    , tileSize
    , toolButtons
    )

{-| Positions on the 180 x 320 canvas, shared by drawing and tap handling.
-}

import Sim.State exposing (Tool(..))


canvasW : Int
canvasW =
    180


canvasH : Int
canvasH =
    320


tileSize : Int
tileSize =
    16


type alias Rect =
    { x : Int, y : Int, w : Int, h : Int }


{-| A bed slot is 2 x 2 tiles so a thumb can hit it (at least 16 x 16 px).
-}
slotRect : Int -> Rect
slotRect i =
    { x = 42 + i * 32, y = 128, w = 32, h = 32 }


toolButtons : List ( Tool, Rect )
toolButtons =
    [ ( Seeds, { x = 4, y = 276, w = 56, h = 40 } )
    , ( Can, { x = 62, y = 276, w = 56, h = 40 } )
    , ( Hands, { x = 120, y = 276, w = 56, h = 40 } )
    ]


hit : Rect -> ( Float, Float ) -> Bool
hit r ( px, py ) =
    px >= toFloat r.x && px < toFloat (r.x + r.w) && py >= toFloat r.y && py < toFloat (r.y + r.h)


{-| Whole-number scale in CSS pixels: the biggest integer number of device
pixels per canvas pixel that fits, so pixels stay crisp on any screen.
-}
scaleFor : Float -> Int -> Int -> Float
scaleFor dpr w h =
    let
        devW =
            toFloat w * dpr

        devH =
            toFloat h * dpr

        k =
            floor (min (devW / toFloat canvasW) (devH / toFloat canvasH)) |> max 1
    in
    toFloat k / dpr
