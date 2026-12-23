module Sim.Calendar exposing (dateLabel, seasonFor)

{-| Week n starts on 1 November + 7 * (n - 1). The game year is not a leap year.
-}

import Content exposing (Season)


monthLengths : List ( String, Int )
monthLengths =
    [ ( "November", 30 )
    , ( "December", 31 )
    , ( "January", 31 )
    , ( "February", 28 )
    , ( "March", 31 )
    , ( "April", 30 )
    , ( "May", 31 )
    , ( "June", 30 )
    , ( "July", 31 )
    , ( "August", 31 )
    , ( "September", 30 )
    , ( "October", 31 )
    ]


{-| "14 March" for the first day of a week. Past the year's end (when she
keeps pottering) the dates carry on round into November.
-}
dateLabel : Int -> String
dateLabel week =
    go (modBy 365 (7 * (week - 1))) monthLengths


go : Int -> List ( String, Int ) -> String
go offset months =
    case months of
        [] ->
            "17 October"

        ( name, len ) :: rest ->
            if offset < len || List.isEmpty rest then
                String.fromInt (offset + 1) ++ " " ++ name

            else
                go (offset - len) rest


seasonFor : List Season -> Int -> Season
seasonFor seasons week =
    case List.filter (\s -> week >= s.firstWeek && week <= s.lastWeek) seasons of
        s :: _ ->
            s

        [] ->
            case List.reverse seasons |> List.head of
                Just s ->
                    s

                Nothing ->
                    -- unreachable: the decoder rejects an empty season list
                    { id = "", name = "", firstWeek = 1, lastWeek = 51, ticksPerWeek = 600, growth = 1, indoorDrying = True, daylight = 5, music = "" }
