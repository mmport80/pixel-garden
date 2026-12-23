module Render.Font exposing (Align(..), draw, shadowed, width)

{-| A small pixel font, drawn as whole-pixel rectangles so it stays sharp when the
canvas is scaled up. Capitals and digits are 5 pixels tall; g, j, p, q and y drop
one pixel below the baseline. Glyphs have their own widths, with 1 pixel between.

The y given to `draw` is the baseline: the bottom row of a capital is y - 1.

-}

import Canvas exposing (Renderable, rect, shapes)
import Canvas.Settings exposing (fill)
import Color exposing (Color)
import Dict exposing (Dict)


type Align
    = Left
    | Center
    | Right


draw : Color -> Align -> ( Float, Float ) -> String -> Renderable
draw colour align ( x, y ) str =
    let
        w =
            toFloat (width str)

        left =
            toFloat
                (round
                    (case align of
                        Left ->
                            x

                        Center ->
                            x - w / 2

                        Right ->
                            x - w
                    )
                )

        top =
            toFloat (round y - 5)

        step c ( cx, acc ) =
            let
                g =
                    glyph c
            in
            ( cx + g.w + 1
            , List.indexedMap
                (\row line ->
                    String.toList line
                        |> List.indexedMap
                            (\col p ->
                                if p == '#' then
                                    Just (rect ( left + toFloat (cx + col), top + toFloat row ) 1 1)

                                else
                                    Nothing
                            )
                        |> List.filterMap identity
                )
                g.rows
                |> List.concat
                |> (++) acc
            )
    in
    shapes [ fill colour ] (String.foldl step ( 0, [] ) str |> Tuple.second)


{-| Text with a dark 1-pixel shadow below and to the right, for text over the scene. -}
shadowed : Color -> Align -> ( Float, Float ) -> String -> List Renderable
shadowed colour align ( x, y ) str =
    [ draw (Color.rgba 0.08 0.06 0.04 0.75) align ( x + 1, y + 1 ) str
    , draw colour align ( x, y ) str
    ]


{-| The width of a string in pixels, without the gap after the last glyph. -}
width : String -> Int
width str =
    String.foldl (\c acc -> acc + (glyph c).w + 1) 0 str - 1 |> max 0


type alias Glyph =
    { w : Int, rows : List String }


glyph : Char -> Glyph
glyph c =
    Dict.get c glyphs |> Maybe.withDefault { w = 3, rows = [] }


glyphs : Dict Char Glyph
glyphs =
    [ ( 'A', [ ".#.", "#.#", "###", "#.#", "#.#" ] )
    , ( 'B', [ "##.", "#.#", "##.", "#.#", "##." ] )
    , ( 'C', [ ".##", "#..", "#..", "#..", ".##" ] )
    , ( 'D', [ "##.", "#.#", "#.#", "#.#", "##." ] )
    , ( 'E', [ "###", "#..", "##.", "#..", "###" ] )
    , ( 'F', [ "###", "#..", "##.", "#..", "#.." ] )
    , ( 'G', [ ".##", "#..", "#.#", "#.#", ".##" ] )
    , ( 'H', [ "#.#", "#.#", "###", "#.#", "#.#" ] )
    , ( 'I', [ "###", ".#.", ".#.", ".#.", "###" ] )
    , ( 'J', [ "..#", "..#", "..#", "#.#", ".#." ] )
    , ( 'K', [ "#.#", "#.#", "##.", "#.#", "#.#" ] )
    , ( 'L', [ "#..", "#..", "#..", "#..", "###" ] )
    , ( 'M', [ "#...#", "##.##", "#.#.#", "#...#", "#...#" ] )
    , ( 'N', [ "#..#", "##.#", "#.##", "#..#", "#..#" ] )
    , ( 'O', [ ".#.", "#.#", "#.#", "#.#", ".#." ] )
    , ( 'P', [ "##.", "#.#", "##.", "#..", "#.." ] )
    , ( 'Q', [ ".#.", "#.#", "#.#", "##.", ".##" ] )
    , ( 'R', [ "##.", "#.#", "##.", "#.#", "#.#" ] )
    , ( 'S', [ ".##", "#..", ".#.", "..#", "##." ] )
    , ( 'T', [ "###", ".#.", ".#.", ".#.", ".#." ] )
    , ( 'U', [ "#.#", "#.#", "#.#", "#.#", "###" ] )
    , ( 'V', [ "#.#", "#.#", "#.#", "#.#", ".#." ] )
    , ( 'W', [ "#...#", "#...#", "#.#.#", "##.##", "#...#" ] )
    , ( 'X', [ "#.#", "#.#", ".#.", "#.#", "#.#" ] )
    , ( 'Y', [ "#.#", "#.#", ".#.", ".#.", ".#." ] )
    , ( 'Z', [ "###", "..#", ".#.", "#..", "###" ] )
    , ( 'a', [ "...", "##.", ".##", "#.#", ".##" ] )
    , ( 'b', [ "#..", "##.", "#.#", "#.#", "##." ] )
    , ( 'c', [ "...", ".##", "#..", "#..", ".##" ] )
    , ( 'd', [ "..#", ".##", "#.#", "#.#", ".##" ] )
    , ( 'e', [ "...", ".#.", "###", "#..", ".##" ] )
    , ( 'f', [ ".##", "#..", "###", "#..", "#.." ] )
    , ( 'g', [ "...", ".##", "#.#", ".##", "..#", "##." ] )
    , ( 'h', [ "#..", "##.", "#.#", "#.#", "#.#" ] )
    , ( 'i', [ "#", ".", "#", "#", "#" ] )
    , ( 'j', [ ".#", "..", ".#", ".#", ".#", "#." ] )
    , ( 'k', [ "#..", "#.#", "##.", "#.#", "#.#" ] )
    , ( 'l', [ "#.", "#.", "#.", "#.", ".#" ] )
    , ( 'm', [ ".....", "####.", "#.#.#", "#.#.#", "#.#.#" ] )
    , ( 'n', [ "...", "##.", "#.#", "#.#", "#.#" ] )
    , ( 'o', [ "...", ".#.", "#.#", "#.#", ".#." ] )
    , ( 'p', [ "...", "##.", "#.#", "#.#", "##.", "#.." ] )
    , ( 'q', [ "...", ".##", "#.#", "#.#", ".##", "..#" ] )
    , ( 'r', [ "...", "#.#", "##.", "#..", "#.." ] )
    , ( 's', [ "...", ".##", "#..", "..#", "##." ] )
    , ( 't', [ ".#.", "###", ".#.", ".#.", "..#" ] )
    , ( 'u', [ "...", "#.#", "#.#", "#.#", ".##" ] )
    , ( 'v', [ "...", "#.#", "#.#", "#.#", ".#." ] )
    , ( 'w', [ ".....", "#...#", "#.#.#", "#.#.#", ".#.#." ] )
    , ( 'x', [ "...", "#.#", ".#.", "#.#", "#.#" ] )
    , ( 'y', [ "...", "#.#", "#.#", "#.#", ".##", "##." ] )
    , ( 'z', [ "...", "###", ".#.", "#..", "###" ] )
    , ( '0', [ "###", "#.#", "#.#", "#.#", "###" ] )
    , ( '1', [ ".#.", "##.", ".#.", ".#.", "###" ] )
    , ( '2', [ "##.", "..#", ".#.", "#..", "###" ] )
    , ( '3', [ "##.", "..#", ".#.", "..#", "##." ] )
    , ( '4', [ "#.#", "#.#", "###", "..#", "..#" ] )
    , ( '5', [ "###", "#..", "##.", "..#", "##." ] )
    , ( '6', [ ".##", "#..", "###", "#.#", "###" ] )
    , ( '7', [ "###", "..#", ".#.", ".#.", ".#." ] )
    , ( '8', [ "###", "#.#", "###", "#.#", "###" ] )
    , ( '9', [ "###", "#.#", "###", "..#", "##." ] )
    , ( ' ', [ ".." ] )
    , ( '.', [ ".", ".", ".", ".", "#" ] )
    , ( ',', [ ".", ".", ".", ".", "#", "#" ] )
    , ( ':', [ ".", "#", ".", "#", "." ] )
    , ( '!', [ "#", "#", "#", ".", "#" ] )
    , ( '?', [ "##.", "..#", ".#.", "...", ".#." ] )
    , ( '\'', [ "#", "#", ".", ".", "." ] )
    , ( '-', [ "..", "..", "##", "..", ".." ] )
    , ( '/', [ "..#", "..#", ".#.", "#..", "#.." ] )
    , ( '+', [ "...", ".#.", "###", ".#.", "..." ] )
    ]
        |> List.map
            (\( c, rows ) ->
                ( c, { w = List.head rows |> Maybe.map String.length |> Maybe.withDefault 3, rows = rows } )
            )
        |> Dict.fromList
