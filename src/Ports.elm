port module Ports exposing (audio, saveGame, vibrate)

{-| The only doors between Elm and JavaScript. JS stores and plays; it never decides.
-}

import Json.Encode as E


port saveGame : String -> Cmd msg


port vibrate : Int -> Cmd msg


{-| Commands for the sound player in js/audio.js, built by Ui.Sound. -}
port audio : E.Value -> Cmd msg
