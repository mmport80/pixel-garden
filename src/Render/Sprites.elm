module Render.Sprites exposing
    ( Sheet(..)
    , Sprites
    , critter
    , empty
    , garden
    , loaded
    , person
    , pest
    , plant
    , plantIcon
    , soil
    , sources
    )

{-| The generated sprite sheets in public/sprites (see art/gen). Each sheet loads on
its own; until one has loaded, the scene draws its plain shapes instead.

    plants.png   one row per crop in plants.json order, 24 x 40 cells:
                 seed, sprout, growing, mature, ready, thirsty, dead;
                 the soil line is row 37
    soil.png     24 x 24 cells: dry, moist, waterlogged, frosted
    pests.png    16 x 16 cells: slug, weed
    icons.png    24 x 24, one per crop: its ready picture, for the seed picker
    critters.png 16 x 16 cells: robin stand, peck, hop facing right, the same facing
                 left, then the cat sitting, flicking its tail, curled asleep
    family.png   rows sister, husband, son; 16 x 24 frames: stand, step, stand, step, kneel
    garden.png   one 180 x 238 backdrop per season, in seasons.json order

-}

import Canvas.Texture as Texture exposing (Texture)


type alias Sprites =
    { plants : Maybe Texture
    , soil : Maybe Texture
    , family : Maybe Texture
    , garden : Maybe Texture
    , pests : Maybe Texture
    , critters : Maybe Texture
    , icons : Maybe Texture
    }


type Sheet
    = Plants
    | Soil
    | Family
    | Garden
    | Pests
    | Critters
    | Icons


empty : Sprites
empty =
    { plants = Nothing, soil = Nothing, family = Nothing, garden = Nothing, pests = Nothing, critters = Nothing, icons = Nothing }


{-| Relative URLs, so they work under the Pages base path as well as in dev. -}
sources : (Sheet -> Maybe Texture -> msg) -> List (Texture.Source msg)
sources toMsg =
    [ Texture.loadFromImageUrl "sprites/plants.png" (toMsg Plants)
    , Texture.loadFromImageUrl "sprites/soil.png" (toMsg Soil)
    , Texture.loadFromImageUrl "sprites/family.png" (toMsg Family)
    , Texture.loadFromImageUrl "sprites/garden.png" (toMsg Garden)
    , Texture.loadFromImageUrl "sprites/pests.png" (toMsg Pests)
    , Texture.loadFromImageUrl "sprites/critters.png" (toMsg Critters)
    , Texture.loadFromImageUrl "sprites/icons.png" (toMsg Icons)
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

        Pests ->
            { sprites | pests = texture }

        Critters ->
            { sprites | critters = texture }

        Icons ->
            { sprites | icons = texture }


cut : Float -> Float -> Float -> Float -> Texture -> Texture
cut x y w h =
    Texture.sprite { x = x, y = y, width = w, height = h }


{-| Row is the crop's place in plants.json; column 0 to 6 as above. -}
plant : Int -> Int -> Sprites -> Maybe Texture
plant row column sprites =
    Maybe.map (cut (toFloat column * 24) (toFloat row * 40) 24 40) sprites.plants


{-| A crop's 24 x 24 picture for the seed picker, row as in plants.png. -}
plantIcon : Int -> Sprites -> Maybe Texture
plantIcon row sprites =
    Maybe.map (cut 0 (toFloat row * 24) 24 24) sprites.icons


{-| A critter frame, 0 to 8 as above. -}
critter : Int -> Sprites -> Maybe Texture
critter column sprites =
    Maybe.map (cut (toFloat column * 16) 0 16 16) sprites.critters


{-| 0 slug, 1 weed. -}
pest : Int -> Sprites -> Maybe Texture
pest column sprites =
    Maybe.map (cut (toFloat column * 16) 0 16 16) sprites.pests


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
