### ArlmUI Quickbar

#### Basic
  This option replace the mainbar with a simple quickbar
  it will anchor itself to the topRight of the game window<\br>
  and will also load after init scripts that are inside the `actionScript` and `requirementScript` tables.</br>
  [Open Quickbar Action Documentation][actionList]</br>
  [Open Quickbar Requirement Documentation][actionList]

#### Button Parameters
  
  `priority` : -- The priority of the button, determine where it placed (Higher -> Top, Lower -> Bottom) in the list</br>
  `action` : -- The action executed when the button is pressed</br>
  `args` : -- The list of argument given to the action</br>
  `requireCond` : -- the condition for requirement
  it can be `all`, `any`</br>
  `require` : -- list of requirement... they can either be a simple string (no args) or a table `["requirementName", [ARGS]]`</br>
  `showWhen` : -- the same as the requirement tables except that it govern if the button is shown/added to the list</br>
  `requireInvert` : -- this boolean will invert the result of the requirement after all the check and the condition</br>
  
  `icon` : -- the icon of the button, centered to the middle of the button</br>
  `base` : -- the base texture when not hovered</br>
  `hover` : -- the base texture when hovered</br>
  `open` : -- the texture when a the linked pane is open</br>
  `openHover` : -- the texture when a the linked pane is open and the button is overerd</br>
  `disabled` : -- the texture when the button is disabled</br>
        
  `paneName` : used to check for if a pane in the framework is open... (actually just check the `Arlmenarum_UI_openedScriptPane` player propertie for a boolean meaning that any pane could be added without registering it by giving it a unregistered paneName.)</br>
  `shotDescription` : -- the title/name of the button(used as the tooltipText in the packed pane)</br>
  `description` : -- the description of the button (get added bellow the shortDescription in the packed pane)</br>

[actionList]: ..\quickbarActionList.md
[requirementList]: ..\quickbarRequirementList.md