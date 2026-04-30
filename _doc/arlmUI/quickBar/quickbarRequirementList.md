### Requirement List for quickbar
  This is a list of requirement for button prepacked with the mod for the packed in quickbar.
  They are used for the `showWhen` and `require` tables of the button.

#### inShip | ()
  Return true if the world id the player is currently in contain `ClientShipWorld`.

#### inOwnShip | ()
  Return true if the world id the player is currently in contain `ClientShipWorld` and the player character uuid.

#### notInOwnShip | ()
  Return true if the world id the player is currently in doesn't contain `ClientShipWorld` and the player character uuid.

#### canBeamDown | (checkIfPlayerCouldDeploy)
  Return true if the player can beam down to the orbited world.

#### canBeamUp | ()
  Return true if the player can beam up from their current position and world while taking into consideration the world beaming rules and the player current gamemode config.

#### canDeploy | ()
  Return true if player.canDeploy() and canBeam and also if the player is close to an asteroid isCloseToAsteroid<br>
  ```
  local canBeam, isCloseToAsteroid = canBeamDown(true)
  Return player.canDeploy() and canBeam, isCloseToAsteroid
  ```

#### hasItemInEssentialSlot | (slotName)
  Return player.essentialItem(slotName or "beamaxe")
  
#### isAdmin | ()
  Check if `player.isAdmin` return `true`... that it.

#### hasCurrency | (name, amount)
  Return true if the player has more than the given amount or 0 of the given Currency.

#### positiveStat | (statName)
  Return status.statPositive(statName)

#### negativeStat | (statName)
  Return not status.statPositive(statName)