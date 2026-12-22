module Ui.Layout exposing
    ( Rect
    , canvasH
    , canvasW
    , greenhouseFrame
    , hit
    , patio
    , pickerPanel
    , pickerRow
    , scaleFor
    , slotRect
    , toolButtons
    , nextWeekButton
    , windowsillWall
    )

{-| Positions on the 180 x 320 canvas, shared by drawing and tap handling.

    top band      0 to 30    meter and date
    garden        34 to 226  five beds on the left, greenhouse on the right
    windowsill    190 to 222 slots on the kitchen wall
    patio         232 to 272
    tool bar      276 to 316

-}

import Sim.Garden as Garden exposing (Place(..))
import Sim.State exposing (Tool(..))


canvasW : Int
canvasW =
    180


canvasH : Int
canvasH =
    320


type alias Rect =
    { x : Int, y : Int, w : Int, h : Int }


{-| Where a slot is drawn and tapped. Slot numbers follow `Garden.placeOf`.
-}
slotRect : Int -> Rect
slotRect i =
    case Garden.placeOf i of
        Bed j ->
            let
                k =
                    i - 3 * j
            in
            { x = 8 + k * 26, y = 40 + j * 30, w = 24, h = 24 }

        Greenhouse ->
            let
                k =
                    i - 15
            in
            { x = 104 + modBy 2 k * 34, y = 48 + (k // 2) * 34, w = 30, h = 30 }

        Windowsill ->
            let
                k =
                    i - 19
            in
            { x = 100 + k * 26, y = 196, w = 24, h = 24 }


greenhouseFrame : Rect
greenhouseFrame =
    { x = 98, y = 42, w = 76, h = 76 }


windowsillWall : Rect
windowsillWall =
    { x = 94, y = 188, w = 86, h = 38 }


patio : Rect
patio =
    { x = 0, y = 232, w = 180, h = 40 }


toolButtons : List ( Tool, Rect )
toolButtons =
    [ ( Seeds, { x = 4, y = 276, w = 40, h = 40 } )
    , ( Can, { x = 48, y = 276, w = 40, h = 40 } )
    , ( Hands, { x = 92, y = 276, w = 40, h = 40 } )
    , ( Fleece, { x = 136, y = 276, w = 40, h = 40 } )
    ]


{-| The Next week button in the bottom band. -}
nextWeekButton : Rect
nextWeekButton =
    { x = 108, y = 284, w = 66, h = 26 }


{-| The seed picker panel, drawn over the garden.
-}
pickerPanel : Rect
pickerPanel =
    { x = 12, y = 34, w = 156, h = 238 }


{-| Crop k's cell in the seed picker: a grid three across, each cell a picture of the
crop with its name under it.
-}
pickerRow : Int -> Rect
pickerRow k =
    { x = 17 + modBy 3 k * 49, y = 52 + (k // 3) * 36, w = 48, h = 35 }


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
