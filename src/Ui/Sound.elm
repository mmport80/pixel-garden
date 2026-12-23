module Ui.Sound exposing (ambience, cue, enabled, music, sfx, suspended)

{-| What to play, decided here and played by js/audio.js: short effects, the music
track (one per season, the title and the birthday party), one-off story cues that
duck the music, and the rain and wind ambience. Names match js/audio.js and
js/songs.js.
-}

import Json.Encode as E
import Ports


send : String -> List ( String, E.Value ) -> Cmd msg
send kind fields =
    Ports.audio (E.object (( "kind", E.string kind ) :: fields))


sfx : String -> Cmd msg
sfx name =
    send "sfx" [ ( "name", E.string name ) ]


{-| The looping track; "" for silence. -}
music : String -> Cmd msg
music name =
    send "music" [ ( "name", E.string name ) ]


{-| A one-off tune over the music, such as the birthday song. -}
cue : String -> Cmd msg
cue name =
    send "cue" [ ( "name", E.string name ) ]


{-| Rain and wind loudness, 0 to 1. -}
ambience : ( Float, Float ) -> Cmd msg
ambience ( rain, wind ) =
    send "ambience" [ ( "rain", E.float rain ), ( "wind", E.float wind ) ]


{-| The sound switch in the menu; the player remembers it on the phone. -}
enabled : Bool -> Cmd msg
enabled on =
    send "enabled" [ ( "on", E.bool on ) ]


{-| Quiet while the app is in the background. -}
suspended : Bool -> Cmd msg
suspended on =
    send "suspend" [ ( "on", E.bool on ) ]
