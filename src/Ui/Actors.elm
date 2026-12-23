module Ui.Actors exposing
    ( Actor
    , Actors
    , Figure
    , figures
    , init
    , runAround
    , tick
    , walkTo
    )

{-| The family moving about the garden. This is presentation only: the simulation
has already done the action by the time she walks over to it, and nothing here
changes the game.

C walks from the middle of the gravel path to the slot that was tapped, kneels to
it, waits a moment and walks home. T does a little run on the grass when he visits.
E stands on the patio with his coffee.

-}

import Ui.Layout as Layout


{-| x is the sprite's left edge and feet the row its feet stand on, in canvas pixels. -}
type alias Actor =
    { x : Float
    , feet : Float
    , home : ( Float, Float )
    , route : List ( Float, Float )
    , speed : Float
    , walkMs : Float
    , kneelOnArrival : Bool
    , kneelMs : Float
    , restMs : Float
    }


type alias Actors =
    { c : Actor
    , t : Actor
    , e : Actor
    }


{-| What the scene draws: who, where, and which frame (0 stand, 1 and 3 steps, 4 kneel),
plus a one-pixel bob on the steps.
-}
type alias Figure =
    { who : String, x : Float, feet : Float, frame : Int }


patioFeet : Float
patioFeet =
    toFloat (Layout.patio.y + 34)


{-| The gravel path, as the left edge of a 16-pixel sprite walking up its middle. -}
pathX : Float
pathX =
    82


actor : Float -> Float -> Actor
actor x speed =
    actorAt ( x, patioFeet ) speed


{-| C waits on the gravel path halfway up the beds, so every job is a short walk. -}
gardenMiddle : ( Float, Float )
gardenMiddle =
    ( pathX, 112 )


actorAt : ( Float, Float ) -> Float -> Actor
actorAt ( x, feet ) speed =
    { x = x
    , feet = feet
    , home = ( x, feet )
    , route = []
    , speed = speed
    , walkMs = 0
    , kneelOnArrival = False
    , kneelMs = 0
    , restMs = 0
    }


init : Actors
init =
    { c = actorAt gardenMiddle 150
    , t = actor 60 95
    , e = actor 104 60
    }


{-| Along the patio or a bed row to the path, up or down the path, then across. -}
routeTo : ( Float, Float ) -> Actor -> List ( Float, Float )
routeTo ( tx, ty ) a =
    [ ( pathX, a.feet ), ( pathX, ty ), ( tx, ty ) ]
        |> List.filter (\( x, y ) -> abs (x - a.x) > 0.5 || abs (y - a.feet) > 0.5)


{-| C goes to a slot and kneels there: she stands just in front of it. -}
walkTo : Int -> Actor -> Actor
walkTo slot a =
    let
        r =
            Layout.slotRect slot

        spot =
            ( toFloat (r.x + r.w // 2 - 8), toFloat (r.y + r.h + 3) )
    in
    { a | route = routeTo spot a, kneelOnArrival = True, kneelMs = 0, restMs = 0 }


{-| T's lap of the grass below the beds, back to where he started. -}
runAround : Actor -> Actor
runAround a =
    { a
        | route = [ ( 40, 218 ), ( 66, 204 ), ( 20, 198 ), ( 12, 214 ), a.home ]
        , kneelOnArrival = False
        , restMs = 0
    }


tick : Float -> Actor -> Actor
tick dt a =
    case a.route of
        ( tx, ty ) :: rest ->
            let
                dx =
                    tx - a.x

                dy =
                    ty - a.feet

                dist =
                    sqrt (dx * dx + dy * dy)

                stepLen =
                    a.speed * dt / 1000
            in
            if dist <= stepLen then
                let
                    arrived =
                        { a | x = tx, feet = ty, route = rest, walkMs = a.walkMs + dt }
                in
                if List.isEmpty rest then
                    if a.kneelOnArrival then
                        { arrived | kneelOnArrival = False, kneelMs = 700, restMs = 1600 }

                    else
                        { arrived | restMs = 1600 }

                else
                    arrived

            else
                { a
                    | x = a.x + dx / dist * stepLen
                    , feet = a.feet + dy / dist * stepLen
                    , walkMs = a.walkMs + dt
                }

        [] ->
            if a.kneelMs > 0 then
                { a | kneelMs = a.kneelMs - dt }

            else if a.restMs > 0 then
                let
                    left =
                        a.restMs - dt
                in
                if left <= 0 && ( a.x, a.feet ) /= a.home then
                    { a | restMs = 0, route = routeTo a.home a, kneelOnArrival = False }

                else
                    { a | restMs = max 0 left }

            else
                a


figure : String -> Actor -> Figure
figure who a =
    { who = who
    , x = toFloat (round a.x)
    , feet = toFloat (round a.feet)
    , frame =
        if not (List.isEmpty a.route) then
            modBy 4 (floor (a.walkMs / 130))

        else if a.kneelMs > 0 then
            4

        else
            0
    }


{-| Back to front, so whoever stands lower on the screen is drawn over the others.
Visitors only appear in the weeks they visit.
-}
figures : List String -> Actors -> List Figure
figures visiting actors =
    [ Just (figure "sister" actors.c)
    , if List.member "son" visiting then
        Just (figure "son" actors.t)

      else
        Nothing
    , if List.member "husband" visiting then
        Just (figure "husband" actors.e)

      else
        Nothing
    ]
        |> List.filterMap identity
        |> List.sortBy .feet
