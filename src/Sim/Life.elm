module Sim.Life exposing (Judgement, afterWeek, beats, checkRequests, judge, topHint)

{-| The parts of the year that are not plants or weather: story beats,
presents, cameo visits, hints and the Garden Show.

`beats` has no randomness, so it can also run when a game starts. The rest
runs at the start of each week, from `afterWeek`, which `Sim.Step` calls.
-}

import Content exposing (Beat, Cameo, Content, Hint, Rosette)
import Dict
import Sim.Garden as Garden exposing (Place(..))
import Sim.Jobs as Jobs
import Sim.Meter as Meter
import Sim.Plants as Plants
import Sim.Rng as Rng
import Sim.State exposing (GameEvent(..), GameState, PlaceState, PlantState, Slot(..), Stage(..))
import Sim.Weather as Weather exposing (Weather(..))


{-| Story beats whose week has come, each played once, with their meter reward.
-}
beats : GameState -> ( GameState, List GameEvent )
beats s0 =
    s0.content.story
        |> List.filter (\b -> b.week <= s0.week && not (List.member b.week s0.beatsDone))
        |> List.foldl playBeat ( s0, [] )


playBeat : Beat -> ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
playBeat beat ( s, evs ) =
    award beat.meter
        ( { s | beatsDone = beat.week :: s.beatsDone }
        , evs ++ [ BeatPlayed beat.week ]
        )


{-| Presents appear once each, the first week the meter reaches their level.
-}
presents : GameState -> ( GameState, List GameEvent )
presents s0 =
    s0.content.show.presents
        |> List.filter (\p -> s0.meter >= p.meter && not (List.member p.id s0.presents))
        |> List.foldl
            (\p ( s, evs ) ->
                ( { s | presents = p.id :: s.presents }, evs ++ [ PresentGiven p.text ] )
            )
            ( s0, [] )


{-| Everything that happens at the start of a week, in order: beats, presents,
cameos, the hint, and the Show on its week.
-}
afterWeek : GameState -> ( GameState, List GameEvent )
afterWeek s0 =
    let
        ( s1, e1 ) =
            beats s0

        ( s2, e2 ) =
            presents s1

        ( s3, e3 ) =
            cake s2

        ( s4, e4 ) =
            cameos s3

        ( s5, e5 ) =
            hint s4

        ( s6, e6 ) =
            show s5

        ( s7, e7 ) =
            askRequests s6

        ( s8, e8 ) =
            checkRequests s7
    in
    ( s8, e1 ++ e2 ++ e3 ++ e4 ++ e5 ++ e6 ++ e7 ++ e8 )


{-| A request is asked in its week (or the first week after it, for a game started
later), as long as there is still time to meet it. One past its week goes quietly.
-}
askRequests : GameState -> ( GameState, List GameEvent )
askRequests s =
    let
        due =
            s.content.requests
                |> List.filter
                    (\r ->
                        r.week <= s.week
                            && s.week < r.by
                            && not (List.member r.id s.requestsOpen)
                            && not (List.member r.id s.requestsMet)
                            && not s.pottering
                    )
                |> List.take 1

        open =
            List.filter (\id -> List.any (\r -> r.id == id && s.week <= r.by) s.content.requests) s.requestsOpen
    in
    ( { s | requestsOpen = open ++ List.map .id due }, List.map (\r -> RequestAsked r.id) due )


{-| Open requests that the garden now meets: thanked, with their meter reward. Run at
each week's start and after each job, so a harvest is thanked straight away.
-}
checkRequests : GameState -> ( GameState, List GameEvent )
checkRequests s =
    let
        met r =
            if r.harvests > 0 then
                (Dict.get r.plant s.harvests |> Maybe.withDefault 0) >= r.harvests

            else
                List.any
                    (\slot ->
                        case slot of
                            Occupied ps ->
                                ps.plant == r.plant && reached r.stage (Content.plantById ps.plant s.content |> Maybe.map (\p -> Plants.stage p ps.points))

                            _ ->
                                False
                    )
                    s.slots

        done =
            s.content.requests
                |> List.filter (\r -> List.member r.id s.requestsOpen && met r)
    in
    List.foldl
        (\r ( st, evs ) ->
            award r.meter
                ( { st
                    | requestsOpen = List.filter ((/=) r.id) st.requestsOpen
                    , requestsMet = r.id :: st.requestsMet
                  }
                , evs ++ [ RequestMet r.id ]
                )
        )
        ( s, [] )
        done


reached : String -> Maybe Stage -> Bool
reached name stage =
    let
        rank st =
            case st of
                Seed ->
                    0

                Sprout ->
                    1

                Growing ->
                    2

                Mature ->
                    3

                Ready ->
                    4

        wanted =
            case name of
                "Sprout" ->
                    1

                "Growing" ->
                    2

                "Mature" ->
                    3

                "Ready" ->
                    4

                _ ->
                    0
    in
    Maybe.map (\st -> rank st >= wanted) stage |> Maybe.withDefault False


{-| A cake on the bench, one week in five, while the meter is 70 or more.
It is there that week only.
-}
cake : GameState -> ( GameState, List GameEvent )
cake s0 =
    if s0.meter < 70 then
        ( s0, [] )

    else
        let
            ( roll, rng1 ) =
                Rng.float s0.rng
        in
        ( { s0 | rng = rng1 }
        , if roll < 0.2 then
            [ CakeOut ]

          else
            []
        )


award : Int -> ( GameState, List GameEvent ) -> ( GameState, List GameEvent )
award delta ( s, evs ) =
    if delta == 0 then
        ( s, evs )

    else
        case Meter.change delta s of
            ( s2, 0 ) ->
                ( s2, evs )

            ( s2, actual ) ->
                ( s2, evs ++ [ MeterChanged actual ] )



-- COUSINS, NEIGHBOURS AND THE CAT


{-| Each cameo rolls for a visit, except whoever came last week. At most
`cameosPerWeek` visit. Visitors are remembered for the next week.
-}
cameos : GameState -> ( GameState, List GameEvent )
cameos s0 =
    let
        cap =
            s0.content.show.cameosPerWeek

        pick : Cameo -> ( List ( Cameo, String ), Int ) -> ( List ( Cameo, String ), Int )
        pick cameo ( acc, rng ) =
            if List.length acc >= cap || List.member cameo.id s0.lastCameo then
                ( acc, rng )

            else
                let
                    ( roll, rng1 ) =
                        Rng.float rng

                    ( lineRoll, rng2 ) =
                        Rng.float rng1

                    -- only lines that suit the week, so nobody talks sunflowers in November
                    fitting =
                        List.filter (\l -> l.from <= s0.week && s0.week <= l.to) cameo.lines
                in
                case List.drop (floor (lineRoll * toFloat (List.length fitting))) fitting |> List.head of
                    Just line ->
                        if roll * 100 < toFloat cameo.chance then
                            ( acc ++ [ ( cameo, line.text ) ], rng2 )

                        else
                            ( acc, rng2 )

                    Nothing ->
                        ( acc, rng2 )

        ( visits, rngAfter ) =
            List.foldl pick ( [], s0.rng ) s0.content.cameos

        s1 =
            { s0 | rng = rngAfter, lastCameo = List.map (\( c, _ ) -> c.id) visits }

        events =
            List.foldl
                (\( cameo, line ) ( s, evs ) -> award cameo.meter ( s, evs ++ [ CameoVisited cameo.name line ] ))
                ( s1, [] )
                visits
    in
    events



-- HINTS


{-| The most urgent hint that is true now, given at most once a week (this
runs once a week). Urgent and high hints are warnings, so they come back each
time they are true; other tips are given once in a game.
-}
hint : GameState -> ( GameState, List GameEvent )
hint s0 =
    case topHint s0 of
        Just h ->
            ( { s0 | hintsSeen = h.id :: s0.hintsSeen }, [ HintGiven h.text ] )

        Nothing ->
            ( s0, [] )


{-| The hint the hint button shows: urgent first, then high, in content order.
Tips that are not warnings are skipped once given.
-}
topHint : GameState -> Maybe Hint
topHint s =
    let
        rank h =
            if h.priority == "urgent" then
                0

            else
                1
    in
    s.content.hints
        |> List.filter (\h -> (repeats h || not (List.member h.id s.hintsSeen)) && conditionMet h.id s)
        |> List.sortBy (\h -> rank h)
        |> List.head


repeats : Hint -> Bool
repeats h =
    h.priority == "urgent" || h.priority == "high"


conditionMet : String -> GameState -> Bool
conditionMet id s =
    case id of
        -- frost and snow kill tender plants, and half the hardy seedlings
        "frost" ->
            Weather.isChilly s.forecast
                && exposedTo
                    (\ps p -> not p.frostProof && (p.tender || isSeedling ps p))
                    s

        -- a gale flattens tall plants that are mature or ready, unless tied in
        "gale" ->
            s.forecast
                == Gale
                && exposedTo
                    (\ps p -> p.tall && not (Jobs.tiedIn ps p) && matureOrReady ps p)
                    s

        "blight" ->
            s.mist

        "parched" ->
            List.any (\ps -> ps.drooped) (occupiedPlants s)

        "over" ->
            List.any (lastRipeWeek s) (occupiedPlants s)

        _ ->
            False


occupiedPlants : GameState -> List PlantState
occupiedPlants s =
    List.filterMap
        (\slot ->
            case slot of
                Occupied ps ->
                    Just ps

                _ ->
                    Nothing
        )
        s.slots


isSeedling : PlantState -> Content.Plant -> Bool
isSeedling ps p =
    let
        stage =
            Plants.stage p ps.points
    in
    stage == Seed || stage == Sprout


matureOrReady : PlantState -> Content.Plant -> Bool
matureOrReady ps p =
    let
        stage =
            Plants.stage p ps.points
    in
    stage == Mature || stage == Ready


{-| Is a plant in an open bed (not under fleece) and matching the test?
-}
exposedTo : (PlantState -> Content.Plant -> Bool) -> GameState -> Bool
exposedTo test s =
    List.indexedMap Tuple.pair s.slots
        |> List.any
            (\( i, slot ) ->
                case ( Garden.placeOf i, slot ) of
                    ( Bed j, Occupied ps ) ->
                        let
                            open =
                                not (placeAt (Bed j) s).covered
                        in
                        open && (Content.plantById ps.plant s.content |> Maybe.map (test ps) |> Maybe.withDefault False)

                    _ ->
                        False
            )


placeAt : Place -> GameState -> PlaceState
placeAt place s =
    List.drop (Garden.placeIndex place) s.places
        |> List.head
        |> Maybe.withDefault { moisture = 0, covered = False, soggyWeeks = 0, coveredSunnyWeeks = 0 }


{-| A ripe crop with one week left before it goes over. -}
lastRipeWeek : GameState -> PlantState -> Bool
lastRipeWeek s ps =
    case Content.plantById ps.plant s.content of
        Just plant ->
            Plants.stage plant ps.points == Ready && not plant.neverOver && ps.readyWeeks >= Plants.keeps s.content.rules plant - 1

        Nothing ->
            False


-- THE GARDEN SHOW


type alias Judgement =
    { rosette : Rosette
    , score : Int
    , entry : Maybe String
    }


{-| Score the entry: the best harvest of the year, plus its bonus, plus the meter.
-}
judge : GameState -> Judgement
judge s =
    let
        entry =
            Maybe.map Tuple.first s.bestHarvest

        bonus =
            case entry of
                Just id ->
                    Dict.get id s.content.show.bonuses |> Maybe.withDefault s.content.show.defaultBonus

                Nothing ->
                    0

        score =
            s.meter + bonus

        sorted =
            List.sortBy (\r -> negate r.min) s.content.show.rosettes

        rosette =
            List.filter (\r -> score >= r.min) sorted
                |> List.head
                |> Maybe.withDefault { name = "Highly commended", colour = "green", min = 0, line = "Plenty to be proud of." }
    in
    { rosette = rosette, score = score, entry = entry }


show : GameState -> ( GameState, List GameEvent )
show s0 =
    if s0.week == s0.content.show.showWeek && s0.rosette == Nothing then
        let
            j =
                judge s0
        in
        ( { s0 | rosette = Just j.rosette.name }, [ ShowJudged j.rosette.name j.rosette.line ] )

    else
        ( s0, [] )
