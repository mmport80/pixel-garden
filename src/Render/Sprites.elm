module Render.Sprites exposing
    ( Sheet(..)
    , Sprites
    , empty
    , garden
    , loaded
    , person
    , plant
    , soil
    , sources
    )

{-| The generated sprite sheets in public/sprites (see art/gen). Each sheet loads on
its own; until one has loaded, the scene draws its plain shapes instead.

    plants.png   one row per crop in plants.json order, 16 x 32 cells:
                 seed, sprout, growing, mature, ready, thirsty, dead
    soil.png     24 x 24 cells: dry, moist, waterlogged, frosted
    family.png   rows sister, husband, son; 16 x 24 frames: stand, step, stand, step, kneel
    garden.png   one 180 x 238 backdrop per season, in seasons.json order

-}

import Canvas.Texture as Texture exposing (Texture)


type alias Sprites =
    { plants : Maybe Texture
    , soil : Maybe Texture
    , family : Maybe Texture
    , garden : Maybe Texture
    }


type Sheet
    = Plants
    | Soil
    | Family
    | Garden


empty : Sprites
empty =
    { plants = Nothing, soil = Nothing, family = Nothing, garden = Nothing }


{-| Relative URLs, so they work under the Pages base path as well as in dev. -}
sources : (Sheet -> Maybe Texture -> msg) -> List (Texture.Source msg)
sources toMsg =
    [ Texture.loadFromImageUrl "sprites/plants.png" (toMsg Plants)
    , Texture.loadFromImageUrl "sprites/soil.png" (toMsg Soil)
    , Texture.loadFromImageUrl "sprites/family.png" (toMsg Family)
    , Texture.loadFromImageUrl "sprites/garden.png" (toMsg Garden)
    ]


loaded : Sheet -> Maybe Texture -> Sprites -> Sprites
loaded sheet texture sprites =
    case sheet of
        Plants ->
            { sprites | plants = texture }

        Soil ->
            { sprites | soil = texture }

        Family ->
            { sprites | family = texture }

        Garden ->
            { sprites | garden = texture }


cut : Float -> Float -> Float -> Float -> Texture -> Texture
cut x y w h =
    Texture.sprite { x = x, y = y, width = w, height = h }


{-| Row is the crop's place in plants.json; column 0 to 6 as above. -}
plant : Int -> Int -> Sprites -> Maybe Texture
plant row column sprites =
    Maybe.map (cut (toFloat column * 16) (toFloat row * 32) 16 32) sprites.plants


{-| 0 dry, 1 moist, 2 waterlogged, 3 frosted. -}
soil : Int -> Sprites -> Maybe Texture
soil column sprites =
    Maybe.map (cut (toFloat column * 24) 0 24 24) sprites.soil


{-| The garden backdrop for a season (its place in seasons.json), canvas rows 34 to 271. -}
garden : Int -> Sprites -> Maybe Texture
garden row sprites =
    Maybe.map (cut 0 (toFloat row * 238) 180 238) sprites.garden


{-| One frame of a family member ("sister", "husband" or "son"), a 16 x 24 cell with
the feet on its bottom row. -}
person : String -> Int -> Sprites -> Maybe Texture
person who frame sprites =
    let
        row =
            case who of
                "husband" ->
                    1

                "son" ->
                    2

                _ ->
                    0
    in
    Maybe.map (cut (toFloat frame * 16) (toFloat row * 24) 16 24) sprites.family
