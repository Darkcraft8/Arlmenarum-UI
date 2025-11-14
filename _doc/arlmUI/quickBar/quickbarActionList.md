### Action List for quickbar
  This is a list of action prepacked with the mod for the [packed in quickbar][packedInQuickbar].

#### playerInteract | (interactionType, config, playerIsSource)
  Execute `player.interact` with the given args, if `playerIsSource` is true then the pane will be given the player as it source.

#### togglePane | (paneName, defaultValueOrPanePath)
  This action will toggle the pane registered to that name in the framework, if it a scripted pane(with the exception of the manipulator upgrade and collection panes) then a small script will be added at the end that will allow to close the pane using the quickbar.

#### toggleBoundPane | (paneName)
  This action will toggle the bound pane of the same name... using this is better for boundPanes due to some due icky with the togglePane function

#### beamUp | ()
  as it same inplies this action will execute `player.warp("ownShip", "beam", false)`.

#### beamDown | ()
  Ditto except it execute `player.warp("orbitedWorld", "beam", false)` instead.

#### deploy | ()
  Ditto except it execute `player.warp("orbitedWorld", "deploy", true)` instead.

#### exec | (scriptPath)
  Existing mostly for compatibility with quickbar obtion that execute a script this action will open a temporary invisible pane that will execute the given script and close itself.

[packedInQuickbar]: packedInOption/quickbar.md