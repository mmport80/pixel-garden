port module Ports exposing (saveGame, vibrate)

{-| The only doors between Elm and JavaScript. JS stores and plays; it never decides.
-}


port saveGame : String -> Cmd msg


port vibrate : Int -> Cmd msg
