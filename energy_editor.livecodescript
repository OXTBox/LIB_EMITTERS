script "energy_editor"
######################################################################################
## ENERGY EDITOR  (LIB_EMITTERS, Sunday, November 22, 2026, Claude Opus, from the owner's note)
## Try energy weapons on two stick figures: PROMPT (cyan) casts, a GLAZE dummy (magenta) takes it.
## A power = an ELEMENT (the look) doing a FORM (the shape and motion); every number is a slider.
## COST and COOLDOWN of every power sit in the strip at the top right and in the cost table
## under the stage (owner, 22 Nov: "best for developers same UI").
##
## KEYS   Space fire (hold: beams last, balls charge)   Enter loop   . one frame (paused)
##        1-9 pick a power   M mutate (shift: big)   D new seed   A / B snapshots   Tab next tab
##        Up / Down in the list pick a power   H help   Escape pause   F4 or ` console
## SCENE  the tab beside POWERS: figures act out a cue sheet (scenes/README.md); Space plays it
## MOUSE  click the stage = fire at that spot; click a row's name = back to the element/form value
## NEEDS  livecode/lib_emitters.livecodescript (beside this file); LIB_DATA if found (saves go to
##        Documents/Data/Emitters/Powers), else LIB_EMITTERS/powers/user
##        For the console LIB_ig3d, for Help > AI port LIB_MCP, both beside LIB_EMITTERS; without them the editor says so
## ENGINE plain LiveCode graphics on a card: NOT Vibecode3D (Engine 1), NOT xRay (Engine 2)
######################################################################################

constant kW = 1200
constant kH = 720
constant kStageL = 236
constant kStageT = 30
constant kStageW = 640
constant kStageH = 420
constant kFigH = 110
constant kTabs = "LOOK,SHAPE,BALL,MOTION,DOTS,BEND,HIT"
constant kBg = "15,9,21"
constant kPanel = "34,34,42"
constant kText = "220,220,224"
constant kDim = "140,140,152"
constant kAccent = "64,224,255"
constant kBorder = "70,70,86"
constant kInk = "124,255,124"
constant kStage = "6,8,14"
constant kGrid = "26,32,46"
constant kFloor = "90,96,120"
constant kPrompt = "0,230,255"
constant kGlaze = "255,70,220"
constant kAngles = "lean,back arm,back forearm,front arm,front forearm,back thigh,back shin,front thigh,front shin,head"
constant kPort = 8773        -- LIB_PORTS/ports.tsv

local sPower, sTab, sLoop, sPaused, sSlow, sLastMS, sT, sFrames, sFpsAt, sFps
local sUserFolder, sLocks, sSnapA, sSnapB, sShowing, sPopupFor, sHelpOn, sPortMine, sConReady, sConDrag
local sCasterX, sDummyHome, sDummyX, sDummyMode, sDummyKick, sDummyRecoil, sFloorY
local sCasterA, sCasterPose, sPoseUntil, sCastAt, sCastTo, sCastHeld, sHeld, sSpaceDown
local sSceneOn, sScene, sSceneText, sSceneFolder, sSceneAway, sScenePose, sSceneLine, sSceneShown, sScenePowers, sScenePowersIn
local sLoopWait, sStepOnce, sGridPts, sFloorPts, sBent, sEscMS, sBudgetAt, sDistance, sBuilt, sAboutAt

-------------------------------------------------------------------- open and close

on preOpenStack
   local tLib
   set the title of me to "Energy Editor | Space fires, 1-9 picks a power, H for help"
   set the rect of me to 200, 32, 200 + kW, 32 + kH
   set the backgroundColor of me to kBg
   put Ed.Folder() & "/livecode/lib_emitters.livecodescript" into tLib
   if there is not a file tLib then
      answer "Not found:" && tLib
      exit preOpenStack
   end if
   start using stack tLib
   Ed.UseLib Ed.Projects() & "/LIB_POWERBAR/livecode/lib_powerbar.livecodescript"
   Ed.UseLib Ed.Folder() & "/livecode/lib_duel.livecodescript"
   Ed.UseLib Ed.Folder() & "/livecode/lib_scene.livecodescript"
   Ed.UseData
   Emit.LoadAll sUserFolder
   Ed.SceneFiles
   Duel.Init Ed.Folder(), Ed.Projects() & "/LIB_POWERBAR"
   if sBuilt is not true then Ed.Build
   put true into sBuilt
   go card "Editor"
   -- openCard may come with messages locked (opened from a script): start the frames anyway
   send "Ed.StartTick" to me in 50 milliseconds
end preOpenStack

on closeStackRequest
   Ed.StopTick
   Draw.End
   set the destroyStack of me to true
   close stack (the mainStack of me)
end closeStackRequest

-- however it closes: the port this editor opened, and the console's own words
on closeStack
   if the short name of the owner of the target is not the short name of me then pass closeStack
   Ed.PortStop
   Ed.ConsoleWords false
   pass closeStack
end closeStack

on openCard
   switch the short name of the target
      case "Editor"
         -- the effects pool comes back from the duel
         if Draw.Group() is not "Stage" then
            Emit.Clear
            Emit.ClearTargets
            Emit.SetStage kStageL, kStageT, kStageL + kStageW, kStageT + kStageH, sFloorY
            Draw.Begin "Stage"
            Ed.PlacePosts
            if sSceneOn is true then Emit.ClearTargets
         end if
         Ed.StartTick
         break
      case "Duel"
         Duel.Open
         Ed.StartTick
         break
      case "About"
         put the milliseconds into sAboutAt
         break
   end switch
   pass openCard
end openCard

on closeCard
   if the short name of the target is "Duel" then Duel.Close
   pass closeCard
end closeCard

-- the folder this file is in (LIB_EMITTERS)
function Ed.Folder
   local tF
   put the effective filename of me into tF
   set the itemDel to "/"
   delete the last item of tF
   set the itemDel to comma
   return tF
end Ed.Folder

-- the projects folder (the one LIB_EMITTERS is in)
function Ed.Projects
   local tF
   put Ed.Folder() into tF
   set the itemDel to "/"
   delete the last item of tF
   return tF
end Ed.Projects

command Ed.UseLib pPath
   if there is a file pPath then
      start using stack pPath
   else
      answer "Not found:" && pPath
   end if
end Ed.UseLib

-- saves go to the Data folder through LIB_DATA when it is there (rule 12), else powers/user
command Ed.UseData
   local tData, tF
   put Ed.Folder() into tF
   set the itemDel to "/"
   delete the last item of tF
   set the itemDel to comma
   put tF & "/LIB_DATA/livecode/lib_data.livecodescript" into tData
   put empty into sUserFolder
   if there is a file tData then
      try
         start using stack tData
         put Data.Folder("Emitters", "Powers") into sUserFolder
      catch tErr
         put empty into sUserFolder
      end try
   end if
   if sUserFolder is empty then
      put Ed.Folder() & "/powers/user" into sUserFolder
      if there is not a folder sUserFolder then create folder sUserFolder
   end if
end Ed.UseData

-------------------------------------------------------------------- building the window

-- colour a template before every create (the owner's rule)
command Ed.Template pType
   switch pType
      case "button"
         reset the templateButton
         set the style of the templateButton to "rectangle"
         set the opaque of the templateButton to true
         set the threeD of the templateButton to false
         set the showBorder of the templateButton to true
         set the borderColor of the templateButton to kBorder
         set the backgroundColor of the templateButton to kPanel
         set the foregroundColor of the templateButton to kText
         set the textColor of the templateButton to kText
         set the hiliteColor of the templateButton to "60,100,160"
         set the textSize of the templateButton to 11
         break
      case "field"
         reset the templateField
         set the opaque of the templateField to true
         set the threeD of the templateField to false
         set the showBorder of the templateField to true
         set the borderColor of the templateField to kBorder
         set the backgroundColor of the templateField to "22,22,28"
         set the foregroundColor of the templateField to kText
         set the textColor of the templateField to kText
         set the textSize of the templateField to 11
         set the margins of the templateField to "4,7,2,0"      -- less, and the engine cuts off the top of the first line
         set the hiliteColor of the templateField to kAccent    -- a chosen line is written in the field's dark background colour
         set the traversalOn of the templateField to true
         break
      case "graphic"
         reset the templateGraphic
         set the foregroundColor of the templateGraphic to kText
         set the backgroundColor of the templateGraphic to kPanel
         set the borderColor of the templateGraphic to kBorder
         set the antialiased of the templateGraphic to true
         break
      case "scrollbar"
         reset the templateScrollbar
         set the style of the templateScrollbar to "scale"
         set the showValue of the templateScrollbar to false
         set the startValue of the templateScrollbar to 0
         set the endValue of the templateScrollbar to 1000
         set the backgroundColor of the templateScrollbar to kPanel
         set the foregroundColor of the templateScrollbar to kAccent
         break
   end switch
end Ed.Template

function Ed.Make pType, pName, pRect, pGroup
   Ed.Template pType
   switch pType
      case "button"
         if pGroup is empty then
            create button pName
         else
            create button pName in group pGroup
         end if
         break
      case "field"
         if pGroup is empty then
            create field pName
         else
            create field pName in group pGroup
         end if
         break
      case "scrollbar"
         if pGroup is empty then
            create scrollbar pName
         else
            create scrollbar pName in group pGroup
         end if
         break
      default
         if pGroup is empty then
            create graphic pName
         else
            create graphic pName in group pGroup
         end if
   end switch
   set the rect of it to pRect
   return it
end Ed.Make

function Ed.Label pName, pText, pRect, pGroup, pColor
   local tF
   put Ed.Make("field", pName, pRect, pGroup) into tF
   set the lockText of tF to true
   set the opaque of tF to false
   set the showBorder of tF to false
   set the traversalOn of tF to false
   set the margins of tF to "2,3,2,0"
   set the bottom of tF to the bottom of tF + 4
   if pColor is not empty then set the textColor of tF to pColor
   set the text of tF to pText
   return tF
end Ed.Label

function Ed.Button pName, pLabel, pRect, pGroup
   local tB
   put Ed.Make("button", pName, pRect, pGroup) into tB
   set the label of tB to pLabel
   return tB
end Ed.Button

command Ed.Build
   local tC, tB, tF, tG, tX, i, tName
   lock screen
   lock messages
   set the name of card 1 to "Developer"
   create card "Editor"
   create card "Duel"
   create card "About"
   go card "Editor"
   set the backgroundColor of this card to kBg
   -- menu bar: green titles (graphics) + one popup button for every menu
   put Ed.Make("graphic", "MenuBar", 0 & comma & 0 & comma & kW & comma & 24) into tG
   set the style of tG to "rectangle"
   set the opaque of tG to true
   set the filled of tG to true
   set the backgroundColor of tG to "10,14,12"
   set the lineSize of tG to 0
   put 8 into tX
   repeat for each item tName in "Power,Element,Form,View,Help"
      put Ed.Make("graphic", "Menu_" & tName, tX & ",2," & (tX + 70) & ",22") into tG
      set the style of tG to "rectangle"
      -- filled in the bar's own colour: a see-through graphic never gets the click (it goes to the bar behind)
      set the opaque of tG to true
      set the filled of tG to true
      set the backgroundColor of tG to "10,14,12"
      set the lineSize of tG to 0
      set the showName of tG to true
      set the label of tG to tName
      set the textColor of tG to kInk
      set the foregroundColor of tG to kInk
      set the textSize of tG to 12
      add 74 to tX
   end repeat
   put Ed.Label("Banner", "ENERGY EDITOR", (kW - 300) & ",3," & (kW - 8) & ",22", empty, kDim) into tF
   set the textAlign of tF to "right"
   Ed.Template "button"
   create button "EdPopup"
   set the style of it to "menu"
   set the menuMode of it to "popup"
   set the backgroundColor of it to empty
   set the visible of it to false
   -- left: the powers
   -- two tabs over the left list: the powers, and the scenes
   Ed.BuildMode "POWERS", "8,28,116,48"
   Ed.BuildMode "SCENE", "120,28,228,48"
   put Ed.Make("field", "PowerList", "8,50,228,520") into tF
   set the listBehavior of tF to true
   set the lockText of tF to true
   set the dontWrap of tF to true
   set the vScrollbar of tF to true
   set the hiliteColor of tF to kAccent
   get Ed.Button("Btn_New", "New", "8,528,78,550")
   get Ed.Button("Btn_Copy", "Copy", "82,528,152,550")
   get Ed.Button("Btn_Delete", "Delete", "156,528,228,550")
   get Ed.Button("Btn_Rename", "Rename", "8,556,110,578")
   get Ed.Button("Btn_Save", "Save", "114,556,228,578")
   -- the stage
   Ed.BuildStage
   -- under the stage
   put kStageT + kStageH + 6 into tC
   get Ed.Button("Btn_Fire", "FIRE (Space)", kStageL & comma & tC & comma & (kStageL + 96) & comma & (tC + 22))
   get Ed.Button("Btn_Loop", "LOOP: off", (kStageL + 100) & comma & tC & comma & (kStageL + 180) & comma & (tC + 22))
   get Ed.Button("Btn_Step", "STEP (.)", (kStageL + 184) & comma & tC & comma & (kStageL + 250) & comma & (tC + 22))
   get Ed.Button("Btn_Clear", "CLEAR", (kStageL + 254) & comma & tC & comma & (kStageL + 314) & comma & (tC + 22))
   get Ed.Button("Btn_Dummy", "DUMMY: stand", (kStageL + 318) & comma & tC & comma & (kStageL + 420) & comma & (tC + 22))
   get Ed.Button("Btn_Duel", "DUEL: PROMPT vs GLAZE  >", "8,584,228,606")
   get Ed.Label("SlowLabel", "SPEED", (kStageL + 428) & comma & (tC + 3) & comma & (kStageL + 470) & comma & (tC + 21), empty, kDim)
   put Ed.Make("scrollbar", "Slow", (kStageL + 470) & comma & tC & comma & (kStageL + 640) & comma & (tC + 22)) into tB
   set the startValue of tB to 10
   set the endValue of tB to 100
   set the thumbPosition of tB to 100
   add 26 to tC
   get Ed.Label("DistLabel", "DUMMY AT", kStageL & comma & (tC + 3) & comma & (kStageL + 64) & comma & (tC + 21), empty, kDim)
   put Ed.Make("scrollbar", "Distance", (kStageL + 64) & comma & tC & comma & (kStageL + 300) & comma & (tC + 22)) into tB
   set the startValue of tB to 60
   set the endValue of tB to 470
   set the thumbPosition of tB to 340
   put Ed.Label("Budget", "", (kStageL + 306) & comma & (tC + 3) & comma & (kStageL + kStageW) & comma & (tC + 21), empty, kDim) into tF
   set the textAlign of tF to "right"
   -- the cost table: every power's cost, cooldown and cast time, typed straight in
   add 28 to tC
   put Ed.Label("CostHead", "COST TABLE" & tab & "element" & tab & "form" & tab & "cost" & tab & "cooldown" & tab & "cast   (type a number, click away)", kStageL & comma & tC & comma & (kStageL + kStageW) & comma & (tC + 18), empty, kAccent) into tF
   set the tabStops of tF to "150,230,300,370,450"
   put Ed.Make("field", "CostTable", kStageL & comma & (tC + 18) & comma & (kStageL + kStageW) & comma & 640) into tF
   set the tabStops of tF to "150,230,300,370,450"
   set the vScrollbar of tF to true
   set the dontWrap of tF to true
   -- right: element, form, the game strip, the tabs
   Ed.BuildRight
   -- bottom bar
   get Ed.Label("SeedLabel", "SEED", "8,650,44,668", empty, kDim)
   put Ed.Make("field", "N_seed", "46,648,150,670") into tF
   get Ed.Button("Btn_Dice", "New seed (D)", "154,648,250,670")
   get Ed.Button("Btn_Mutate", "Mutate (M)", "254,648,340,670")
   get Ed.Button("Btn_MutateBig", "Big mutate", "344,648,430,670")
   get Ed.Button("Btn_SnapA", "Keep as A", "440,648,520,670")
   get Ed.Button("Btn_SnapB", "Keep as B", "524,648,604,670")
   get Ed.Button("Btn_Swap", "Show A / B", "608,648,700,670")
   get Ed.Button("Btn_Revert", "Revert", "704,648,780,670")
   get Ed.Button("Btn_Export", "Copy text", "784,648,876,670")
   put Ed.Label("Status", "", "8,678," & (kW - 8) & ",700", empty, kText) into tF
   -- help and pause notes over the stage
   put Ed.Make("field", "Help", (kStageL + 40) & comma & (kStageT + 30) & comma & (kStageL + kStageW - 40) & comma & (kStageT + kStageH - 30)) into tF
   set the lockText of tF to true
   set the backgroundColor of tF to "12,12,20"
   set the text of tF to Ed.HelpText()
   set the visible of tF to false
   put Ed.Label("PauseNote", "PAUSED   Escape goes on   . steps one frame", (kStageL + 160) & comma & (kStageT + 8) & comma & (kStageL + 480) & comma & (kStageT + 26), empty, kInk) into tF
   set the textAlign of tF to "center"
   set the visible of tF to false
   Ed.BuildScene
   Ed.BuildConsole
   Ed.BuildOtherCards
   go card "Editor"
   unlock messages
   -- the effects pool sits in the stage group, over the figures
   Draw.Begin "Stage"
   put "LOOK" into sTab
   Ed.ShowMode
   Ed.ShowTab "LOOK"
   Ed.FillList
   if Power.Exists("fire ball") then
      Ed.Select "fire ball"
   else
      Ed.Select line 1 of Power.List()
   end if
   unlock screen
   Ed.Status "Ready. Space fires" && sPower & ". Saves go to" && sUserFolder
end Ed.Build

command Ed.BuildStage
   local tG, tR, i, tX, tY, tPts, tL
   put kStageL & comma & kStageT & comma & (kStageL + kStageW) & comma & (kStageT + kStageH) into tR
   create group "Stage"
   set the rect of it to tR
   set the lockLoc of it to true
   set the showBorder of it to false
   set the margins of it to 0
   put Ed.Make("graphic", "StageBg", tR, "Stage") into tG
   set the style of tG to "rectangle"
   set the opaque of tG to true
   set the filled of tG to true
   set the backgroundColor of tG to kStage
   set the lineSize of tG to 0
   put kStageT + kStageH - 40 into sFloorY
   put kStageL + 110 into sCasterX
   put 340 into sDistance
   put sCasterX + sDistance into sDummyHome
   put sDummyHome into sDummyX
   -- grid: every 40 px, each line in 20 px steps so it can bend
   repeat with tX = kStageL + 20 to kStageL + kStageW - 20 step 40
      put empty into tL
      repeat with tY = kStageT + 10 to sFloorY step 20
         put tX & comma & tY & cr after tL
      end repeat
      delete the last char of tL
      put Emit.Join(tPts, tL) into tPts
   end repeat
   repeat with tY = kStageT + 20 to sFloorY - 20 step 40
      put empty into tL
      repeat with tX = kStageL + 10 to kStageL + kStageW - 10 step 20
         put tX & comma & tY & cr after tL
      end repeat
      delete the last char of tL
      put Emit.Join(tPts, tL) into tPts
   end repeat
   put tPts into sGridPts
   put Ed.Make("graphic", "Grid", tR, "Stage") into tG
   set the style of tG to "polygon"
   set the filled of tG to false
   set the foregroundColor of tG to kGrid
   set the lineSize of tG to 1
   set the points of tG to sGridPts
   put empty into tPts
   repeat with tX = kStageL to kStageL + kStageW step 10
      put tX & comma & sFloorY & cr after tPts
   end repeat
   delete the last char of tPts
   put tPts into sFloorPts
   put Ed.Make("graphic", "Floor", tR, "Stage") into tG
   set the style of tG to "polygon"
   set the filled of tG to false
   set the foregroundColor of tG to kFloor
   set the lineSize of tG to 2
   set the points of tG to sFloorPts
   -- three posts for chains to jump to
   repeat with i = 1 to 3
      put Ed.Make("graphic", "Post" & i, tR, "Stage") into tG
      set the style of tG to "polygon"
      set the filled of tG to false
      set the foregroundColor of tG to "110,110,130"
      set the lineSize of tG to 3
   end repeat
   Ed.PlacePosts
   -- the figures
   put Ed.Make("graphic", "CasterFig", tR, "Stage") into tG
   set the style of tG to "polygon"
   set the filled of tG to false
   set the foregroundColor of tG to kPrompt
   set the lineSize of tG to 3
   set the capStyle of tG to "round"
   set the joinStyle of tG to "round"
   put Ed.Make("graphic", "DummyFig", tR, "Stage") into tG
   set the style of tG to "polygon"
   set the filled of tG to false
   set the foregroundColor of tG to kGlaze
   set the lineSize of tG to 3
   set the capStyle of tG to "round"
   set the joinStyle of tG to "round"
   put Ed.Label("CasterName", "PROMPT", (sCasterX - 40) & comma & (sFloorY + 6) & comma & (sCasterX + 40) & comma & (sFloorY + 24), "Stage", kPrompt) into tG
   set the textAlign of tG to "center"
   put Ed.Label("DummyName", "GLAZE", (sDummyX - 40) & comma & (sFloorY + 6) & comma & (sDummyX + 40) & comma & (sFloorY + 24), "Stage", kGlaze) into tG
   set the textAlign of tG to "center"
   put Fig.Pose("stand") into sCasterA
   put "stand" into sCasterPose
   put "stand" into sDummyMode
   put 0 into sDummyKick
   put 0 into sDummyRecoil
   Emit.SetStage kStageL, kStageT, kStageL + kStageW, kStageT + kStageH, sFloorY
end Ed.BuildStage

-- posts stand behind the dummy (chain lightning jumps along them); never between the two
-- figures, or every low shot would hit a post first
command Ed.PlacePosts
   local i, tX, tTop, tGap
   put max(14, min(50, (kStageL + kStageW - 16 - sDummyHome) / 3)) into tGap
   repeat with i = 1 to 3
      put min(kStageL + kStageW - 12, sDummyHome + tGap * i) into tX
      put sFloorY - 50 - i * 6 into tTop
      set the points of graphic ("Post" & i) to tX & comma & sFloorY & cr & tX & comma & tTop & cr & tX - 6 & comma & tTop & cr & tX + 6 & comma & tTop
      Emit.SetTarget "post" & i, tX, tTop, 12, tX & comma & tTop
   end repeat
end Ed.PlacePosts

command Ed.BuildRight
   local tX, tY, tB, tF, tTab, tK, tInfo, tKind, tLabel, tGroup, tName, i
   put 884 into tX
   get Ed.Label("ElemLabel", "ELEMENT", tX & ",30," & (tX + 70) & ",50", empty, kDim)
   get Ed.Button("B_element", "fire", (tX + 72) & ",28," & (kW - 8) & ",50")
   get Ed.Label("FormLabel", "FORM", tX & ",56," & (tX + 70) & ",76", empty, kDim)
   get Ed.Button("B_form", "ball", (tX + 72) & ",54," & (kW - 8) & ",76")
   -- the game strip: always on screen
   put Ed.Make("graphic", "GameStrip", tX & ",82," & (kW - 8) & ",132") into tB
   set the style of tB to "rectangle"
   set the opaque of tB to true
   set the filled of tB to true
   set the backgroundColor of tB to "28,40,34"
   set the lineSize of tB to 1
   set the foregroundColor of tB to kInk
   get Ed.Label("R_cost", "COST", (tX + 4) & ",86," & (tX + 74) & ",104", empty, kInk)
   get Ed.Make("field", "N_cost", (tX + 76) & ",84," & (tX + 130) & ",104")
   get Ed.Label("R_cooldown", "COOLDOWN s", (tX + 140) & ",86," & (tX + 240) & ",104", empty, kInk)
   get Ed.Make("field", "N_cooldown", (tX + 244) & ",84," & (kW - 12) & ",104")
   get Ed.Label("R_castTime", "CAST s", (tX + 4) & ",110," & (tX + 74) & ",128", empty, kInk)
   get Ed.Make("field", "N_castTime", (tX + 76) & ",108," & (tX + 130) & ",128")
   get Ed.Label("R_glyph", "GLYPH", (tX + 140) & ",110," & (tX + 240) & ",128", empty, kInk)
   get Ed.Make("field", "N_glyph", (tX + 244) & ",108," & (kW - 12) & ",128")
   -- tab strip
   put 0 into i
   repeat for each item tTab in kTabs
      put Ed.Make("graphic", "TabBtn_" & tTab, (tX + i * 44) & ",138," & (tX + i * 44 + 43) & ",158") into tB
      set the style of tB to "rectangle"
      set the opaque of tB to true
      set the filled of tB to true
      set the lineSize of tB to 1
      set the showName of tB to true
      set the label of tB to tTab
      set the textSize of tB to 10
      set the textColor of tB to kText
      add 1 to i
   end repeat
   -- one group of rows per tab
   repeat for each item tTab in kTabs
      put "Tab_" & tTab into tGroup
      create group tGroup
      set the showBorder of it to false
      set the margins of it to 0
      put 166 into tY
      repeat for each line tK in Emit.Keys(tTab)
         Ed.BuildRow tK, tY, tGroup
         add 22 to tY
      end repeat
   end repeat
end Ed.BuildRight

-- one parameter row: name | slider or swatch or list button or checkbox | number | lock
command Ed.BuildRow pKey, pY, pGroup
   local tInfo, tKind, tLabel, tF, tB, tX
   put 884 into tX
   put Emit.KeyInfo(pKey) into tInfo
   set the itemDel to tab
   put item 2 of tInfo into tKind
   put item 6 of tInfo into tLabel
   set the itemDel to comma
   put Ed.Label("R_" & pKey, tLabel, tX & comma & (pY + 2) & comma & (tX + 102) & comma & (pY + 20), pGroup, kText) into tF
   set the toolTip of tF to pKey & ": click to go back to the element / form value"
   if tKind is "num" or tKind is "int" then
      put Ed.Make("scrollbar", "S_" & pKey, (tX + 104) & comma & pY & comma & (tX + 226) & comma & (pY + 20), pGroup) into tB
      get Ed.Make("field", "N_" & pKey, (tX + 230) & comma & pY & comma & (tX + 278) & comma & (pY + 20), pGroup)
   else if tKind is "color" then
      put Ed.Make("graphic", "W_" & pKey, (tX + 104) & comma & (pY + 2) & comma & (tX + 226) & comma & (pY + 18), pGroup) into tB
      set the style of tB to "rectangle"
      set the opaque of tB to true
      set the filled of tB to true
      set the lineSize of tB to 1
      set the toolTip of tB to "click to pick a colour"
      get Ed.Make("field", "N_" & pKey, (tX + 230) & comma & pY & comma & (tX + 278) & comma & (pY + 20), pGroup)
      set the textSize of it to 9
   else if tKind is "bool" then
      put Ed.Make("button", "C_" & pKey, (tX + 104) & comma & pY & comma & (tX + 226) & comma & (pY + 20), pGroup) into tB
      set the style of tB to "checkbox"
      set the opaque of tB to false
      set the showBorder of tB to false
      set the label of tB to "on"
      set the rect of tB to (tX + 104) & comma & pY & comma & (tX + 226) & comma & (pY + 20)
   else
      -- lists and powers: a button that pops its choices
      get Ed.Button("B_" & pKey, "", (tX + 104) & comma & pY & comma & (tX + 278) & comma & (pY + 20), pGroup)
   end if
   if tKind is "num" or tKind is "int" or tKind is "color" then
      put Ed.Make("button", "K_" & pKey, (tX + 104) & comma & pY & comma & (tX + 226) & comma & (pY + 20), pGroup) into tB
      set the style of tB to "checkbox"
      set the opaque of tB to false
      set the showBorder of tB to false
      set the label of tB to space      -- empty shows the button's name
      set the toolTip of tB to "lock: Mutate leaves it alone"
      set the rect of tB to (tX + 282) & comma & pY & comma & (tX + 304) & comma & (pY + 20)
   end if
end Ed.BuildRow

command Ed.BuildOtherCards
   local tF
   go card "Developer"
   set the backgroundColor of this card to kBg
   go card "Duel"
   set the backgroundColor of this card to kBg
   Duel.Build
   go card "About"
   set the backgroundColor of this card to kBg
   put Ed.Label("AboutText", Ed.AboutText(), "40,30,1160,640", empty, kText) into tF
   set the textSize of tF to 13
   set the dontWrap of tF to false
   -- the way back: this button, a click anywhere, or Escape (owner, 12 Dec)
   put Ed.Button("Btn_Return", "Click to Return  (or Escape)", "480,660,720,692", empty) into tF
   set the textSize of tF to 13
end Ed.BuildOtherCards

function Ed.AboutText
   local tT
   put "Sunday, November 22, 2026" & cr after tT
   put "Stack name: energy_editor    Part of LIB_EMITTERS, free software (GPL 3)" & cr & cr after tT
   put "BUILT TO: try energy weapons drawn as lines made of math (lightning, fire, plasma, photon, sound and heat) on two stick figures, and tune every number of a power: its look, its shape, its vector ball, its motion, its dots, how it bends the lines around it, what it does to the target, and its cost and cooldown." & cr & cr after tT
   put "HOW:" & cr after tT
   put "  - Pick a power on the left (or keys 1-9). Space fires it at the GLAZE dummy; hold Space for beams and to charge balls." & cr after tT
   put "  - Click on the stage to fire at that spot. Enter repeats the power by itself (LOOP)." & cr after tT
   put "  - ELEMENT and FORM (top right) change what it is; the tabs hold every number. Click a row's name to undo your change to it." & cr after tT
   put "  - COST / COOLDOWN / CAST sit in the green strip; the cost table under the stage lists every power." & cr after tT
   put "  - M mutates the unlocked numbers, D gives a new seed (a new shape, same numbers), A / B keep two versions to compare." & cr after tT
   put "  - Save writes the power to your Data folder (Emitters/Powers); Revert reads it back." & cr after tT
   put "  - The SCENE tab: the two figures act out a cue sheet of plain lines (who, does what, when). Change a line and press PLAY." & cr after tT
   put "  - Escape pauses (period then steps one frame); H shows the keys." & cr after tT
   put "  - F4 (or View > Console) opens a line to type xTalk in: Power. and Tab lists the calls. Help > AI port lets an AI on this computer do the same." & cr & cr after tT
   put "TELL US: was it fun, which powers look right, which look wrong? https://github.com/OXTBox/LIB_EMITTERS/issues" after tT
   return tT
end Ed.AboutText

function Ed.HelpText
   return "KEYS" & cr & cr & "Space        fire (hold: beams last, balls charge)" & cr & "Enter        loop on / off" & cr & ".            one frame (when paused)" & cr & "1 - 9        pick a power (Up / Down in the list too)" & cr & "M / shift-M  mutate a little / a lot" & cr & "D            new seed" & cr & "A / B        keep this version as A / B" & cr & "Tab          next tab" & cr & "Escape       pause" & cr & "F4 or `      console" & cr & "H            this help (a click here closes it)" & cr & cr & "SCENE tab: Space plays, . one frame, Enter loop." & cr & "Click the stage to fire at a spot." & cr & "Click a row's name: back to the element / form value."
end Ed.HelpText

-------------------------------------------------------------------- showing a power

command Ed.FillList
   local tL, tOut, tN
   repeat for each line tN in Power.List()
      put tN & cr after tOut
   end repeat
   delete the last char of tOut
   set the text of field "PowerList" to tOut
   Ed.FillCostTable
end Ed.FillList

command Ed.FillCostTable
   local tOut, tN
   repeat for each line tN in Power.List()
      put tN & tab & Power.Get(tN, "element") & tab & Power.Get(tN, "form") & tab & Power.Get(tN, "cost") & tab & Power.Get(tN, "cooldown") & tab & Power.Get(tN, "castTime") & cr after tOut
   end repeat
   delete the last char of tOut
   set the text of field "CostTable" to tOut
end Ed.FillCostTable

command Ed.Select pName
   local tN
   if pName is empty or not Power.Exists(pName) then exit Ed.Select
   put pName into sPower
   set the wholeMatches to true
   put lineOffset(pName, the text of field "PowerList") into tN
   set the wholeMatches to false
   if tN > 0 then set the hilitedLine of field "PowerList" to tN
   put empty into sSnapA
   put empty into sSnapB
   Ed.ShowPower
   Ed.Status pName & ":" && Power.Get(pName, "element") && "+" && Power.Get(pName, "form") & ". Space fires."
end Ed.Select

command Ed.ShowPower
   local tK
   lock screen
   set the label of button "B_element" to Power.Get(sPower, "element")
   set the label of button "B_form" to Power.Get(sPower, "form")
   repeat for each line tK in Emit.Keys()
      Ed.ShowKey tK
   end repeat
   unlock screen
end Ed.ShowPower

command Ed.ShowKey pKey
   local tInfo, tKind, tMin, tMax, tV, tLocked
   put Emit.KeyInfo(pKey) into tInfo
   set the itemDel to tab
   put item 2 of tInfo into tKind
   put item 3 of tInfo into tMin
   put item 4 of tInfo into tMax
   set the itemDel to comma
   put Power.Get(sPower, pKey) into tV
   if there is a field ("N_" & pKey) then set the text of field ("N_" & pKey) to tV
   if there is a scrollbar ("S_" & pKey) and tMax > tMin then
      -- moved by the script, not by the user: its scrollbarDrag would write a rounded value into the power
      put the lockMessages into tLocked
      lock messages
      set the thumbPosition of scrollbar ("S_" & pKey) to round((tV - tMin) / (tMax - tMin) * 1000)
      set the lockMessages to tLocked
   end if
   if there is a graphic ("W_" & pKey) then set the backgroundColor of graphic ("W_" & pKey) to Emit.RGB(tV)
   if there is a button ("B_" & pKey) then set the label of button ("B_" & pKey) to tV
   if there is a button ("C_" & pKey) then set the hilite of button ("C_" & pKey) to (tV is true)
   -- the power's own values are bold; the rest come from the element / form
   if there is a field ("R_" & pKey) then
      if Power.Own(sPower, pKey) then
         set the textStyle of field ("R_" & pKey) to "bold"
      else
         set the textStyle of field ("R_" & pKey) to "plain"
      end if
   end if
end Ed.ShowKey

command Ed.ShowTab pTab
   local tT
   put pTab into sTab
   lock screen
   repeat for each item tT in kTabs
      set the visible of group ("Tab_" & tT) to (tT is pTab)
      if tT is pTab then
         set the backgroundColor of graphic ("TabBtn_" & tT) to "60,100,160"
      else
         set the backgroundColor of graphic ("TabBtn_" & tT) to kPanel
      end if
   end repeat
   unlock screen
end Ed.ShowTab

command Ed.Set pKey, pValue
   Power.Set sPower, pKey, pValue
   Ed.ShowKey pKey
   if pKey is among the items of "cost,cooldown,castTime" then Ed.FillCostTable
end Ed.Set

command Ed.Status pText
   if there is a field ("Status") then set the text of field "Status" to pText
end Ed.Status

-------------------------------------------------------------------- the loop

command Ed.StartTick
   Ed.StopTick
   put the milliseconds into sLastMS
   if sT is not a number then put 0 into sT
   put 0 into sFrames
   put the milliseconds into sFpsAt
   send "Ed.Tick" to me in 16 milliseconds
end Ed.StartTick

command Ed.StopTick
   local tL
   repeat for each line tL in the pendingMessages
      if item 3 of tL is "Ed.Tick" then cancel item 1 of tL
   end repeat
end Ed.StopTick

on Ed.Tick
   local tNow, tDT, tC, tOld, tErr
   put the milliseconds into tNow
   put (tNow - sLastMS) / 1000 into tDT
   put tNow into sLastMS
   if tDT > 0.1 then put 0.1 into tDT
   if sSlow is not a number then put 1 into sSlow
   multiply tDT by sSlow
   if sPaused is true then
      if sStepOnce is true then
         put 1 / 30 into tDT
         put false into sStepOnce
      else
         put 0 into tDT
      end if
   end if
   put the defaultStack into tOld
   set the defaultStack to the short name of me
   if the short name of this card is "Editor" then
      try
         Ed.Frame tDT
      catch tErr
         Ed.Status "error in the frame:" && line 1 of tErr
      end try
   else if the short name of this card is "Duel" then
      try
         Duel.Frame tDT
      catch tErr
         set the text of field "Du_Info" to "error in the duel:" && line 1 of tErr
      end try
   end if
   -- frames a second
   add 1 to sFrames
   if tNow - sFpsAt >= 1000 then
      put sFrames into sFps
      put 0 into sFrames
      put tNow into sFpsAt
   end if
   if tNow - sBudgetAt >= 250 and the short name of this card is "Editor" then
      put tNow into sBudgetAt
      Ed.ShowBudget
   end if
   set the defaultStack to tOld
   send "Ed.Tick" to me in 16 milliseconds
end Ed.Tick

command Ed.Frame pDT
   local tTo, tHits, tL, tFig, tA, tLift, tDummyA, tPhase, tChest, tId, tAlive, tPts
   add pDT to sT
   if sSceneOn is true then
      Ed.SceneFrame pDT
      exit Ed.Frame
   end if
   -- Space let go: beams end, charged balls fly
   if sSpaceDown is true and not (32 is among the items of keysDown()) then
      put false into sSpaceDown
      put false into sCastHeld
      if sHeld is not empty then
         Emit.Release sHeld
         put empty into sHeld
         put sT + 0.25 into sPoseUntil
      end if
   end if
   -- the dummy
   put 0 into tLift
   switch sDummyMode
      case "walk"
         put sDummyHome + sin(sT * 1.2) * 70 into sDummyX
         put Fig.Walk(sT * 0.9) into tDummyA
         break
      case "jump"
         put sDummyHome into sDummyX
         put max(0, sin(sT * 3)) * 70 into tLift
         if tLift > 2 then
            put Fig.Pose("jump") into tDummyA
         else
            put Fig.Pose("stand") into tDummyA
         end if
         break
      default
         put sDummyHome into sDummyX
         put Fig.Pose("stand") into tDummyA
   end switch
   if sDummyRecoil > 0 then
      subtract pDT from sDummyRecoil
      put Fig.Pose("recoil") into tDummyA
   end if
   put sDummyKick * max(0, 1 - pDT * 4) into sDummyKick
   put Fig.Points(tDummyA, min(kStageL + kStageW - 20, sDummyX + sDummyKick), sFloorY, kFigH, -1, tLift) into tFig
   put tFig["chest"] into tChest
   Emit.SetTarget "dummy", item 1 of tChest, item 2 of tChest, round(kFigH * 0.3), tFig["pts"]
   put Emit.Bend(tFig["pts"], "figures") into tPts
   set the points of graphic "DummyFig" to tPts
   -- the caster: wind up, cast, back to standing
   if sPoseUntil is a number and sT >= sPoseUntil and sHeld is empty and sCastAt is empty then
      put "stand" into sCasterPose
      put empty into sPoseUntil
   end if
   put Fig.Lerp(sCasterA, Fig.Pose(sCasterPose), min(1, pDT * 14)) into sCasterA
   put Fig.Points(sCasterA, sCasterX, sFloorY, kFigH, 1, 0) into tFig
   set the points of graphic "CasterFig" to Emit.Bend(tFig["pts"], "figures")
   if sCastAt is a number and sT >= sCastAt then
      put empty into sCastAt
      if sCastTo is empty then
         put tChest into tTo
      else
         put sCastTo into tTo
      end if
      put Emit.Fire(sPower, tFig["hand"], tTo, "caster", empty, sCastHeld) into tId
      if sCastHeld is true and tId is not empty then
         put tId into sHeld
      else
         put sT + 0.35 into sPoseUntil
      end if
   end if
   if sHeld is not empty then
      if Emit.Alive(sHeld) then
         Emit.Hold sHeld, tChest, tFig["hand"]
      else
         put empty into sHeld
         put sT + 0.25 into sPoseUntil
      end if
   end if
   -- the effects
   Emit.Step pDT
   put Emit.Hits() into tHits
   set the itemDel to tab
   repeat for each line tL in tHits
      if item 2 of tL is "dummy" then
         put 0.35 into sDummyRecoil
         put min(80, sDummyKick + item 5 of tL * 0.12) into sDummyKick
      end if
   end repeat
   set the itemDel to comma
   -- the stage's own lines bend
   if Emit.Sources() is not empty then
      set the points of graphic "Floor" to Emit.Bend(sFloorPts, "floor")
      set the points of graphic "Grid" to Emit.Bend(sGridPts, "grid")
      put true into sBent
   else if sBent is true then
      set the points of graphic "Floor" to sFloorPts
      set the points of graphic "Grid" to sGridPts
      put false into sBent
   end if
   Draw.Frame
   -- loop: fire again a moment after everything is gone (afterburns do not count)
   if sLoop is true and sCastAt is empty and sHeld is empty then
      put false into tAlive
      repeat for each line tId in Emit.Ids()
         if Emit.Info(tId, "form") is not "afterburn" then put true into tAlive
      end repeat
      if tAlive then
         put empty into sLoopWait
      else if sLoopWait is empty then
         put sT + 0.5 into sLoopWait
      else if sT >= sLoopWait then
         put empty into sLoopWait
         Ed.Fire empty, false
      end if
   end if
end Ed.Frame

command Ed.ShowBudget
   local tC, tText, tSize
   put Emit.Counts() into tC
   put "fx" && item 1 of tC & "  dots" && item 2 of tC & "  lines" && item 3 of tC & "  ms" && item 4 of tC & "  fps" && sFps into tText
   if Power.Get(sPower, "form") is among the items of "ball,bit" and Power.Get(sPower, "sphere") is not "orb" then
      put Emit.ModelSize(sPower) into tSize
      put "  ball" && item 1 of tSize & "v" && item 2 of tSize & "e" after tText
   end if
   set the text of field "Budget" to tText
   if item 4 of tC > 15 or item 3 of tC > 300 then
      set the textColor of field "Budget" to "255,90,90"
   else
      set the textColor of field "Budget" to kDim
   end if
end Ed.ShowBudget

-- start a cast: the wind-up pose, then the power leaves the hand after castTime
command Ed.Fire pTo, pHeld
   local tForm
   if sSceneOn is true then exit Ed.Fire
   if sPower is empty or sCastAt is not empty or sHeld is not empty then exit Ed.Fire
   put Power.Get(sPower, "form") into tForm
   if tForm is "beam" then
      put "beam" into sCasterPose
   else if tForm is "ball" and Power.Get(sPower, "charge") > 0 and pHeld is true then
      put "charge" into sCasterPose
   else
      put "cast" into sCasterPose
   end if
   put (pHeld is true) and (tForm is "beam" or (tForm is "ball" and Power.Get(sPower, "charge") > 0)) into sCastHeld
   put pTo into sCastTo
   put sT + Power.Get(sPower, "castTime") into sCastAt
end Ed.Fire

-------------------------------------------------------------------- keys

function Ed.Typing
   local tT
   put the long id of the target into tT
   if word 1 of tT is "field" and the lockText of the target is false then return true
   return false
end Ed.Typing

-- F4: the console, as in the games
on functionKey pKey
   if pKey is not 4 or the short name of this card is not "Editor" then pass functionKey
   Ed.Console
end functionKey

on keyDown pKey
   if Ed.Typing() then pass keyDown
   if the short name of this card is not "Editor" then pass keyDown
   -- the scene has its own few keys; the power keys would work unseen
   if sSceneOn is true and pKey is not among the items of " ,.,h,`" then exit keyDown
   switch pKey
      case space
         if sSceneOn is true then
            Ed.ScenePlay
         else if sSpaceDown is not true then
            put true into sSpaceDown
            Ed.Fire empty, true
         end if
         break
      case "."
         Ed.StepOnce
         break
      case "m"
         if the shiftKey is down then
            Ed.Mutate 0.35
         else
            Ed.Mutate 0.1
         end if
         break
      case "d"
         Ed.Dice
         break
      case "a"
         put Power.Array(sPower) into sSnapA
         Ed.Status "kept as A"
         break
      case "b"
         put Power.Array(sPower) into sSnapB
         Ed.Status "kept as B"
         break
      case "h"
         put not (sHelpOn is true) into sHelpOn
         set the visible of field "Help" to sHelpOn
         break
      case "`"
         Ed.Console
         break
      default
         if pKey is an integer and pKey >= 1 and pKey <= 9 then
            Ed.Select line pKey of Power.List()
         else
            pass keyDown
         end if
   end switch
end keyDown

on returnKey
   if Ed.Typing() or the short name of this card is not "Editor" then pass returnKey
   Ed.ToggleLoop
end returnKey

on enterKey
   if Ed.Typing() or the short name of this card is not "Editor" then pass enterKey
   Ed.ToggleLoop
end enterKey

on tabKey
   if Ed.Typing() or the short name of this card is not "Editor" then pass tabKey
   if sSceneOn is true then exit tabKey
   set the itemDel to comma
   get itemOffset(sTab, kTabs)
   if it >= the number of items of kTabs then
      Ed.ShowTab item 1 of kTabs
   else
      Ed.ShowTab item (it + 1) of kTabs
   end if
end tabKey

on escapeKey
   -- debounced: one press, one change
   if sEscMS is a number and the milliseconds - sEscMS < 300 then exit escapeKey
   put the milliseconds into sEscMS
   -- in the console: Escape only gives the keys back to the editor
   if Ed.ConsoleTyping() then
      focus on nothing
      Ed.Status "The keys are the editor's again. F4 hides the console."
      exit escapeKey
   end if
   if the short name of this card is "Duel" then
      Duel.TogglePause
      exit escapeKey
   end if
   if the short name of this card is not "Editor" then
      Ed.Return
      exit escapeKey
   end if
   put not (sPaused is true) into sPaused
   set the visible of field "PauseNote" to sPaused
   if sPaused then
      Ed.Status "Paused. Escape goes on, period steps one frame."
   else
      Ed.Status "Going on."
   end if
end escapeKey

-- back to the editor from About (or any card that is neither the editor nor the duel)
command Ed.Return
   go card "Editor"
   Ed.Status "Back in the editor."
end Ed.Return

-- an arrow key no script takes flips to the next card: keep it to fields (moving the cursor, the list)
on arrowKey pKey
   if word 1 of the name of the target is not "field" then exit arrowKey
   if the short name of the target is "PowerList" and pKey is among the items of "up,down" then Ed.PickSoon
   pass arrowKey
end arrowKey

-- the list moves its lit line first (the arrow's own action), then the editor follows it.
-- Only one waits at a time: a held key does not pile them up
command Ed.PickSoon
   local tL
   repeat for each line tL in the pendingMessages
      if item 3 of tL is "Ed.PickLit" then cancel item 1 of tL
   end repeat
   send "Ed.PickLit" to me in 3 milliseconds
end Ed.PickSoon

on Ed.PickLit
   local tOld, tName
   put the defaultStack into tOld
   set the defaultStack to the short name of me
   if the short name of this card is "Editor" then
      put line (the hilitedLine of field "PowerList") of the text of field "PowerList" into tName
      if tName is not empty and tName is not sPower then Ed.Select tName
   end if
   set the defaultStack to tOld
end Ed.PickLit

command Ed.StepOnce
   if sSceneOn is true then
      Act.Stop
      Act.Seek Act.Now() + 1 / 30
      Ed.SceneClock
   else
      put true into sStepOnce
   end if
end Ed.StepOnce

command Ed.ToggleLoop
   if sSceneOn is true then
      Act.Loop not Act.Looping()
      if Act.Looping() then
         set the label of button "Sc_Loop" to "LOOP: on"
      else
         set the label of button "Sc_Loop" to "LOOP: off"
      end if
      exit Ed.ToggleLoop
   end if
   put not (sLoop is true) into sLoop
   if sLoop then
      set the label of button "Btn_Loop" to "LOOP: on"
   else
      set the label of button "Btn_Loop" to "LOOP: off"
   end if
end Ed.ToggleLoop

-------------------------------------------------------------------- the console (LIB_ig3d's lib_console)

-- one group: a bar to drag it by, a close button, the answers, the line. Over the cost table until dragged
command Ed.BuildConsole
   local tG, tF, tL, tT, tR
   put kStageL into tL
   put 506 into tT
   put kStageL + kStageW into tR
   create group "Console"
   set the margins of it to 0
   set the showBorder of it to false
   put Ed.Make("graphic", "ConBar", tL & comma & tT & comma & tR & comma & (tT + 19), "Console") into tG
   set the style of tG to "rectangle"
   set the opaque of tG to true
   set the filled of tG to true
   set the backgroundColor of tG to "40,90,55"
   set the lineSize of tG to 0
   set the showName of tG to true
   set the label of tG to "CONSOLE     drag it here     F4 hides it"
   set the textSize of tG to 11
   set the textColor of tG to "200,255,200"
   set the foregroundColor of tG to "200,255,200"
   put Ed.Button("ConClose", "X", (tR - 22) & comma & tT & comma & tR & comma & (tT + 19), "Console") into tF
   set the backgroundColor of tF to "40,90,55"
   set the traversalOn of tF to false
   set the toolTip of tF to "Close the console (F4)"
   put Ed.Make("field", "ConOut", tL & comma & (tT + 19) & comma & tR & comma & (tT + 114), "Console") into tF
   set the lockText of tF to true
   set the traversalOn of tF to false
   set the vScrollbar of tF to true
   set the backgroundColor of tF to "8,20,12"
   set the textColor of tF to kInk
   set the textFont of tF to "Courier New"
   put Ed.Make("field", "ConIn", tL & comma & (tT + 114) & comma & tR & comma & (tT + 138), "Console") into tF
   set the dontWrap of tF to true
   set the backgroundColor of tF to "10,26,14"
   set the textColor of tF to kInk
   set the textFont of tF to "Courier New"
   set the textSize of tF to 12
   set the lockLoc of group "Console" to true
   set the visible of group "Console" to false
end Ed.BuildConsole

function Ed.ConsoleShown
   return the visible of group "Console" of card "Editor" of me
end Ed.ConsoleShown

-- true while the console's line has the keyboard
function Ed.ConsoleTyping
   local tErr
   if sConReady is not true then return false
   try
      return Con.Typing()
   catch tErr
      return false
   end try
end Ed.ConsoleTyping

-- pShow empty: shown / hidden
command Ed.Console pShow
   local tWhy, tIn
   if pShow is empty then put not Ed.ConsoleShown() into pShow
   if pShow then
      put Ed.ConsoleReady() into tWhy
      if tWhy is not empty then
         Ed.Status tWhy
         exit Ed.Console
      end if
   end if
   Ed.ConsoleWords pShow
   set the visible of group "Console" of card "Editor" of me to pShow
   if pShow then
      set the layer of group "Console" of card "Editor" of me to top
      put the long id of field "ConIn" of card "Editor" of me into tIn
      Con.Refocus tIn
   else
      focus on nothing
   end if
end Ed.Console

-- the libraries and the line's keys, the first time; empty, or why there is no console
function Ed.ConsoleReady
   local tLib, tErr, tIn
   if sConReady is true then return empty
   put Ed.Projects() & "/LIB_ig3d/livecode/lib_console.livecodescript" into tLib
   try
      if "LibConsole" is not among the lines of the stacksInUse then
         if there is not a file tLib then return "The console needs LIB_ig3d in the folder beside LIB_EMITTERS: https://github.com/OXTBox/LIB_ig3d"
         start using stack tLib
      end if
      -- it also loads the 3D engine's words, which a download may not have: ours come after (Ed.ConsoleWords)
      Con.Load
      put the long id of field "ConIn" of card "Editor" of me into tIn
      Con.Attach tIn, the long id of field "ConOut" of card "Editor" of me, the long id of me
      set the text of field "ConOut" of card "Editor" of me to "Type Power. and press Tab for its calls; Return runs the line; Up / Down: lines before; help: the groups." & cr & "Escape gives the keys back to the editor. Try:  Ed.Fire"
   catch tErr
      return "No console:" && line 1 of tErr
   end try
   put true into sConReady
   return empty
end Ed.ConsoleReady

-- the word list is one for the whole program: ours while our console is open, then the 3D engine's again
command Ed.ConsoleWords pOurs
   local tErr
   if sConReady is not true then exit Ed.ConsoleWords
   try
      if pOurs then
         Suggest.Load Ed.Folder() & "/powers/console_words.txt"
         if the result is not empty then
            Ed.Status "Console:" && the result
         end if
      else
         Suggest.Load
      end if
   catch tErr
      -- no word list: the console still runs what is typed
   end try
end Ed.ConsoleWords

-- a console line runs here, so the editor's own handlers and values can be reached
on Con.DoHere pGlobals, pCode, pIsValue
   local tAnswer
   set the defaultStack to the short name of me
   if pIsValue then
      do pGlobals & cr & "put (" & pCode & ") into tAnswer"
      return tAnswer
   end if
   do pGlobals & cr & pCode
   -- the editor's own commands give nothing back: what is left in the result is some inner call's
   if word 1 of pCode begins with "Ed." then return empty
   return the result
end Con.DoHere

-- dragged by its bar, never out of the window
on mouseDown pButton
   if the short name of the target is not "ConBar" then pass mouseDown
   put (the mouseH - the left of group "Console") & comma & (the mouseV - the top of group "Console") into sConDrag
end mouseDown

on mouseMove pX, pY
   if sConDrag is empty then pass mouseMove
   Ed.ConsoleTo pX - item 1 of sConDrag, pY - item 2 of sConDrag
end mouseMove

on mouseRelease
   put empty into sConDrag
   pass mouseRelease
end mouseRelease

command Ed.ConsoleTo pLeft, pTop
   local tG
   put the long id of group "Console" of card "Editor" of me into tG
   put max(0, min(kW - the width of tG, pLeft)) into pLeft
   put max(24, min(kH - the height of tG, pTop)) into pTop      -- under the menu bar
   set the topLeft of tG to round(pLeft) & comma & round(pTop)
end Ed.ConsoleTo

-------------------------------------------------------------------- scenes: the tab beside POWERS (lib_scene does the acting)

command Ed.BuildMode pName, pRect
   local tG
   put Ed.Make("graphic", "Mode_" & pName, pRect) into tG
   set the style of tG to "rectangle"
   set the opaque of tG to true
   set the filled of tG to true
   set the lineSize of tG to 1
   set the showName of tG to true
   set the label of tG to pName
   set the textSize of tG to 11
   set the textColor of tG to kText
end Ed.BuildMode

command Ed.ShowMode
   if sSceneOn is true then
      set the backgroundColor of graphic "Mode_SCENE" to "60,100,160"
      set the backgroundColor of graphic "Mode_POWERS" to kPanel
   else
      set the backgroundColor of graphic "Mode_SCENE" to kPanel
      set the backgroundColor of graphic "Mode_POWERS" to "60,100,160"
   end if
end Ed.ShowMode

-- the poses, the scenes and the scenes' own powers: the shipped ones, then the user's
command Ed.SceneFiles
   local tFolder, tF, tName, tText
   put Ed.Folder() & "/scenes/user" into sSceneFolder
   if sUserFolder ends with "/Powers" then put char 1 to -7 of sUserFolder & "Scenes" into sSceneFolder
   repeat for each item tFolder in Ed.Folder() & "/scenes" & comma & sSceneFolder
      if there is not a folder tFolder then next repeat
      if there is a file (tFolder & "/poses.txt") then Act.LoadPoses Ed.SceneFile(tFolder & "/poses.txt")
      repeat for each line tF in files(tFolder)
         put tFolder & "/" & tF into tName
         if tF ends with ".power.txt" then
            put Ed.SceneFile(tName) into tText
            put tText into sScenePowers[Ed.PowerNameIn(tText)]
         end if
         if tF ends with ".scene.txt" then
            put Ed.SceneFile(tName) into tText
            put char 1 to -11 of tF into tName
            replace "_" with space in tName
            put tText into sSceneText[tName]
         end if
      end repeat
   end repeat
end Ed.SceneFiles

-- the scenes' own powers are there only while the SCENE tab is: in the POWERS list they would
-- move the number keys along. A power of that name that is there already stays as it is
command Ed.ScenePowers pIn
   local tName
   if pIn is true then
      repeat for each key tName in sScenePowers
         if not Power.Exists(tName) then
            get Power.LoadText(sScenePowers[tName])
            put tName & cr after sScenePowersIn
         end if
      end repeat
   else
      repeat for each line tName in sScenePowersIn
         if tName is not empty then Power.Delete tName
      end repeat
      put empty into sScenePowersIn
   end if
end Ed.ScenePowers

function Ed.SceneFile pPath
   local tText
   put textDecode(URL ("binfile:" & pPath), "UTF-8") into tText
   replace crlf with cr in tText
   return tText
end Ed.SceneFile

function Ed.PowerNameIn pText
   local tL
   set the itemDel to tab
   repeat for each line tL in pText
      if item 1 of tL is "name" then return item 2 of tL
   end repeat
   return empty
end Ed.PowerNameIn

command Ed.BuildScene
   local tG, tF, tB, tY, i, tC
   create group "SceneUI"
   put it into tG
   set the showBorder of tG to false
   set the margins of tG to 0
   -- left: the scenes and the poses
   put Ed.Make("field", "Sc_List", "8,50,228,200", "SceneUI") into tF
   Ed.SceneListLook tF
   get Ed.Button("Sc_New", "New", "8,206,78,228", "SceneUI")
   get Ed.Button("Sc_Save", "Save", "82,206,152,228", "SceneUI")
   get Ed.Button("Sc_Revert", "Revert", "156,206,228,228", "SceneUI")
   get Ed.Label("Sc_PosesHead", "POSES (click one, move its sliders)", "8,240,228,258", "SceneUI", kAccent)
   put Ed.Make("field", "Sc_Poses", "8,260,228,550", "SceneUI") into tF
   Ed.SceneListLook tF
   get Ed.Button("Sc_PoseNew", "New pose", "8,556,110,578", "SceneUI")
   get Ed.Button("Sc_PoseSave", "Save poses", "114,556,228,578", "SceneUI")
   -- under the stage: play, time, the cue sheet
   put kStageT + kStageH + 6 into tC
   get Ed.Button("Sc_Play", "PLAY (Space)", kStageL & comma & tC & comma & (kStageL + 96) & comma & (tC + 22), "SceneUI")
   get Ed.Button("Sc_Loop", "LOOP: off", (kStageL + 100) & comma & tC & comma & (kStageL + 180) & comma & (tC + 22), "SceneUI")
   get Ed.Button("Sc_Start", "TO THE START", (kStageL + 254) & comma & tC & comma & (kStageL + 350) & comma & (tC + 22), "SceneUI")
   add 26 to tC
   put Ed.Make("scrollbar", "Sc_Time", kStageL & comma & tC & comma & (kStageL + 530) & comma & (tC + 22), "SceneUI") into tB
   put Ed.Label("Sc_Clock", "", (kStageL + 534) & comma & (tC + 3) & comma & (kStageL + kStageW) & comma & (tC + 21), "SceneUI", kDim) into tF
   set the textAlign of tF to "right"
   add 26 to tC
   get Ed.Label("Sc_CuesHead", "CUE SHEET:  when | who | does | settings | what", kStageL & comma & (tC + 3) & comma & (kStageL + 500) & comma & (tC + 21), "SceneUI", kAccent)
   get Ed.Button("Sc_Go", "GO TO THIS LINE", (kStageL + 520) & comma & (tC - 1) & comma & (kStageL + kStageW) & comma & (tC + 20), "SceneUI")
   put Ed.Make("field", "Sc_Cues", kStageL & comma & (tC + 22) & comma & (kStageL + kStageW) & comma & 670, "SceneUI") into tF
   set the textFont of tF to "Consolas"
   set the dontWrap of tF to true
   set the vScrollbar of tF to true
   set the hScrollbar of tF to true
   -- right: one slider an angle, and what a cue can say
   get Ed.Label("Sc_PoseName", "", "884,30,1192,48", "SceneUI", kAccent)
   put 52 into tY
   repeat with i = 1 to 10
      get Ed.Label("Sc_AL" & i, item i of kAngles, "884," & (tY + 2) & ",986," & (tY + 20), "SceneUI", kText)
      put Ed.Make("scrollbar", "Sc_A" & i, "988," & tY & ",1140," & (tY + 20), "SceneUI") into tB
      set the startValue of tB to -180
      set the endValue of tB to 180
      get Ed.Label("Sc_AN" & i, "", "1144," & (tY + 2) & ",1192," & (tY + 20), "SceneUI", kText)
      add 22 to tY
   end repeat
   put Ed.Make("field", "Sc_Guide", "884," & (tY + 8) & ",1192,670", "SceneUI") into tF
   set the lockText of tF to true
   set the vScrollbar of tF to true
   set the text of tF to Ed.SceneGuide()
   set the visible of tG to false
end Ed.BuildScene

command Ed.SceneListLook pField
   set the listBehavior of pField to true
   set the lockText of pField to true
   set the dontWrap of pField to true
   set the vScrollbar of pField to true
   set the hiliteColor of pField to kAccent
end Ed.SceneListLook

function Ed.SceneGuide
   local tT
   put "WHEN" & cr & "3.5  seconds from the start" & cr & "+0.5  after what is above has ended" & cr & "with  together with the line above (with +0.5: a bit later)" & cr & cr into tT
   put "A FIGURE (two at once: PROMPT,GLAZE)" & cr after tT
   put "place  x=0 to 640; face=right; color=#FF8040" & cr & "walk  to=300; dur=4; arms=phone" & cr & "slide  to=280" & cr & "turn  face=left" & cr & "pose  pose=kneel; dur=0.5; ease=over" & cr after tT
   put "leap  to=130; height=150; spin=-360; pose=dragon; land=crouch" & cr & "bounce  low=guard_low; rate=1.9; dur=5" & cr & "say  text=hello; dur=1.5" & cr & cr after tT
   put "A THING (any name)" & cr & "hold  by=PROMPT; hand=back; color=#80F0FF" & cr & "fall  to=330; dur=0.9" & cr & "take  by=GLAZE" & cr & cr after tT
   put "THE STAGE" & cr & "title  text=ROUND ONE" & cr & "fx  power=fire burst; at=middle; up=80; to=GLAZE" & cr & "wait  dur=1" & cr & cr after tT
   put "ease: smooth, linear, in, out, over, bounce" after tT
   return tT
end Ed.SceneGuide

-- to the SCENE tab (true) or back to the powers (false)
command Ed.SceneMode pOn
   local tI, tName, tId
   if (pOn is true) = (sSceneOn is true) then exit Ed.SceneMode
   lock screen
   Emit.Clear
   if pOn is true then
      put true into sSceneOn
      Ed.ScenePowers true
      put empty into sCastAt
      put empty into sHeld
      put false into sSpaceDown
      -- everything that belongs to the powers goes away, and is remembered
      put empty into sSceneAway
      repeat with tI = 1 to the number of controls of this card
         put the short name of control tI of this card into tName
         put the long owner of control tI of this card into tId
         if word 1 of tId is "group" then next repeat
         if not the visible of control tI of this card then next repeat
         if tName begins with "Menu" or tName begins with "Mode_" or tName is among the items of "Banner,Stage,Status,Help,PauseNote,Btn_Step,SlowLabel,Slow,Console,SceneUI" then next repeat
         put the id of control tI of this card & cr after sSceneAway
      end repeat
      repeat for each line tI in sSceneAway
         set the visible of control id tI of this card to false
      end repeat
      set the visible of group "SceneUI" to true
      Emit.ClearTargets
      Act.Begin "Stage", kStageL, sFloorY, "CasterFig,DummyFig,CasterName,DummyName,Post1,Post2,Post3"
      set the text of field "Sc_List" to Ed.SceneNames()
      set the text of field "Sc_Poses" to Act.Poses()
      if sScene is empty then
         if sSceneText["meet cute"] is not empty then
            Ed.SceneOpen "meet cute"
         else
            Ed.SceneOpen line 1 of Ed.SceneNames()
         end if
      else
         Ed.SceneOpen sScene
      end if
      if sScenePose is empty then put "guard" into sScenePose
      Ed.ScenePoseShow
   else
      Ed.SceneRead
      Act.End
      put false into sSceneOn
      Ed.ScenePowers false
      set the visible of group "SceneUI" to false
      repeat for each line tI in sSceneAway
         if tI is not empty then set the visible of control id tI of this card to true
      end repeat
      put empty into sSceneAway
      Ed.PlacePosts
      Ed.ShowTab sTab
      Ed.Status "The powers again. Space fires" && sPower & "."
   end if
   Ed.ShowMode
   unlock screen
end Ed.SceneMode

function Ed.SceneNames
   local tN
   put the keys of sSceneText into tN
   sort lines of tN
   return tN
end Ed.SceneNames

command Ed.SceneOpen pName
   if sSceneText[pName] is empty then exit Ed.SceneOpen
   put pName into sScene
   put sSceneText[pName] into sSceneShown
   set the text of field "Sc_Cues" to sSceneShown
   set the wholeMatches to true
   set the hilitedLine of field "Sc_List" to lineOffset(pName, the text of field "Sc_List")
   set the wholeMatches to false
   Act.Stop
   Emit.Clear
   Act.Load sSceneText[pName], kStageW
   Act.Seek 0
   put empty into sSceneLine
   Ed.SceneClock
   Ed.SceneSays pName & ": Space plays it."
end Ed.SceneOpen

-- the status line: what is wrong with the sheet, else pText
command Ed.SceneSays pText
   if Act.Errors() is empty then
      Ed.Status pText
   else
      Ed.Status "In the cue sheet," && line 1 of Act.Errors()
   end if
end Ed.SceneSays

-- the typed sheet becomes the scene (only when it was changed); the time stays
command Ed.SceneRead
   local tText, tT
   put the text of field "Sc_Cues" into tText
   if tText is sSceneShown then exit Ed.SceneRead
   put tText into sSceneShown
   put tText into sSceneText[sScene]
   put Act.Now() into tT
   Act.Load tText, kStageW
   Act.Seek tT
   Ed.SceneSays "The cue sheet is read. Save keeps it."
end Ed.SceneRead

command Ed.ScenePlay
   Ed.SceneRead
   if Act.Playing() then
      Act.Stop
      Ed.Status "Stopped. Space goes on."
   else
      if Act.Now() >= Act.Length() then Emit.Clear
      Ed.ScenePowers true
      Act.Play
      if Act.Errors() is not empty then Ed.SceneSays empty
   end if
end Ed.ScenePlay

command Ed.SceneFrame pDT
   Act.Frame pDT
   Emit.Step pDT
   get Emit.Hits()
   Draw.Frame
   if Act.Playing() then Ed.SceneClock
   if Act.Playing() is (the label of button "Sc_Play" is "PLAY (Space)") then
      if Act.Playing() then
         set the label of button "Sc_Play" to "STOP (Space)"
      else
         set the label of button "Sc_Play" to "PLAY (Space)"
      end if
   end if
end Ed.SceneFrame

-- the slider, the clock, and the note of the cue that is on
command Ed.SceneClock
   local tCue, tNote
   -- a slider moved by a script says scrollbarDrag too, as if a hand did it: not here
   lock messages
   if Act.Length() > 0 then set the thumbPosition of scrollbar "Sc_Time" to round(Act.Now() / Act.Length() * 1000)
   unlock messages
   set the text of field "Sc_Clock" to format("%.1f", Act.Now()) && "/" && format("%.1f", Act.Length()) && "s"
   put Act.CueAt(Act.Now()) into tCue
   set the itemDel to tab
   if item 1 of tCue is sSceneLine then exit Ed.SceneClock
   put item 1 of tCue into sSceneLine
   put item 2 of tCue into tNote
   if tNote is not empty and Act.Errors() is empty then Ed.Status "line" && sSceneLine & ":" && tNote
end Ed.SceneClock

command Ed.SceneClick pName, pTarget
   local tL, tT
   switch pName
      case "Sc_Play"
         Ed.ScenePlay
         break
      case "Sc_Loop"
         Ed.ToggleLoop
         break
      case "Sc_Start"
         Act.Stop
         Emit.Clear
         Act.Seek 0
         Ed.SceneClock
         break
      case "Sc_Go"
         Ed.SceneRead
         put word 2 of the selectedLine of field "Sc_Cues" into tL
         put Act.LineTime(tL) into tT
         if tT is empty then
            Ed.Status "Click a line of the cue sheet first."
         else
            Act.Stop
            Emit.Clear
            Act.Seek tT
            Ed.SceneClock
         end if
         break
      case "Sc_List"
         Ed.SceneRead
         Ed.SceneOpen the selectedText of pTarget
         break
      case "Sc_New"
         Ed.SceneNew
         break
      case "Sc_Save"
         Ed.SceneSave
         break
      case "Sc_Revert"
         Ed.SceneRevert
         break
      case "Sc_Poses"
         if the selectedText of pTarget is empty then break
         put the selectedText of pTarget into sScenePose
         Act.Stop
         Ed.ScenePoseShow
         Act.Preview Act.Pose(sScenePose)
         Ed.Status "The first figure shows" && sScenePose & ". Move its sliders; PLAY goes back to the scene."
         break
      case "Sc_PoseNew"
         Ed.ScenePoseNew
         break
      case "Sc_PoseSave"
         Ed.SceneWrite sSceneFolder & "/poses.txt", Act.PosesText()
         break
   end switch
end Ed.SceneClick

command Ed.SceneDrag pName, pPos
   local i, tA, tT
   if pName is "Sc_Time" then
      Act.Stop
      Emit.Clear
      Act.Seek pPos / 1000 * Act.Length()
      Ed.SceneClock
      exit Ed.SceneDrag
   end if
   if not (pName begins with "Sc_A") then exit Ed.SceneDrag
   put char 5 to -1 of pName into i
   put Act.Pose(sScenePose) into tA
   put round(pPos) into item i of tA
   Act.SetPose sScenePose, tA
   set the text of field ("Sc_AN" & i) to round(pPos)
   -- the scene uses the new pose at once
   put Act.Now() into tT
   Act.Stop
   Act.Load sSceneText[sScene], kStageW
   Act.Seek tT
   Act.Preview tA
end Ed.SceneDrag

command Ed.ScenePoseShow
   local i, tA
   put Act.Pose(sScenePose) into tA
   set the text of field "Sc_PoseName" to "POSE:" && sScenePose
   lock messages
   repeat with i = 1 to 10
      set the thumbPosition of scrollbar ("Sc_A" & i) to item i of tA
      set the text of field ("Sc_AN" & i) to round(item i of tA)
   end repeat
   unlock messages
   set the wholeMatches to true
   set the hilitedLine of field "Sc_Poses" to lineOffset(sScenePose, the text of field "Sc_Poses")
   set the wholeMatches to false
end Ed.ScenePoseShow

command Ed.ScenePoseNew
   local tName
   ask "Name of the new pose (it starts as" && sScenePose & "):" with "my_pose"
   put Ed.CleanName(it) into tName
   if tName is empty then exit Ed.ScenePoseNew
   replace space with "_" in tName
   if Act.HasPose(tName) then
      answer "There is already a pose called" && tName & "."
      exit Ed.ScenePoseNew
   end if
   Act.SetPose tName, Act.Pose(sScenePose)
   put tName into sScenePose
   set the text of field "Sc_Poses" to Act.Poses()
   Ed.ScenePoseShow
   Act.Stop
   Act.Preview Act.Pose(tName)
end Ed.ScenePoseNew

command Ed.SceneNew
   local tName, tText
   Ed.SceneRead
   ask "Name of the new scene:" with "my scene"
   put Ed.CleanName(it) into tName
   if tName is empty then exit Ed.SceneNew
   replace "_" with space in tName
   if sSceneText[tName] is not empty then
      answer "There is already a scene called" && tName & "."
      exit Ed.SceneNew
   end if
   put "# SCENE " && tName & cr into tText
   put "when | who    | does  | settings              | what" & cr after tText
   put "0    | PROMPT | place | x=60; face=right      | they come in" & cr after tText
   put "with | GLAZE  | place | x=580; face=left      |" & cr after tText
   put "with | PROMPT | walk  | to=270                |" & cr after tText
   put "with | GLAZE  | walk  | to=370                |" & cr after tText
   put "+0.2 | PROMPT | say   | text=hello!; dur=1.5  |" & cr after tText
   put tText into sSceneText[tName]
   set the text of field "Sc_List" to Ed.SceneNames()
   Ed.SceneOpen tName
end Ed.SceneNew

function Ed.SceneFileName pName
   replace space with "_" in pName
   return pName & ".scene.txt"
end Ed.SceneFileName

command Ed.SceneSave
   Ed.SceneRead
   Ed.SceneWrite sSceneFolder & "/" & Ed.SceneFileName(sScene), sSceneText[sScene]
end Ed.SceneSave

command Ed.SceneWrite pPath, pText
   if there is not a folder sSceneFolder then create folder sSceneFolder
   put textEncode(pText, "UTF-8") into URL ("binfile:" & pPath)
   if the result is empty then
      Ed.Status "Saved to" && pPath
   else
      Ed.Status "Could not save:" && the result
   end if
end Ed.SceneWrite

command Ed.SceneRevert
   local tFile
   put sSceneFolder & "/" & Ed.SceneFileName(sScene) into tFile
   if there is not a file tFile then put Ed.Folder() & "/scenes/" & Ed.SceneFileName(sScene) into tFile
   if there is not a file tFile then
      Ed.Status "No file for" && sScene && "yet."
      exit Ed.SceneRevert
   end if
   put Ed.SceneFile(tFile) into sSceneText[sScene]
   Ed.SceneOpen sScene
   Ed.Status "Read back from" && tFile
end Ed.SceneRevert

-------------------------------------------------------------------- the AI port (LIB_MCP): off until the user turns it on

function Ed.PortOn
   local tErr
   try
      return DevServer.Running()
   catch tErr
      return false      -- LIB_MCP is not loaded
   end try
end Ed.PortOn

-- the number it listens on: ours, or that of whoever opened this editor with a port (the Game Browser)
function Ed.Port
   local tPort, tErr
   try
      put DevServer.Port() into tPort
   catch tErr
   end try
   if tPort is empty then return kPort
   return tPort
end Ed.Port

-- Help > AI port
command Ed.PortMenu
   if Ed.PortOn() then
      Ed.PortSwitch false
      exit Ed.PortMenu
   end if
   answer "Turn the AI port on?" & cr & cr & \
         "An AI on this computer can then use this editor: make powers, fire them, look at the window." & cr & cr & \
         "A program that uses the port can run any script, with the same rights as you: read, change and delete files. It answers this computer only, and only with the password in its file in C:\LIB_MCP (new each time). Turn it off when you are done." & cr & cr & \
         "Windows may ask about network access, sometimes behind other windows." with "Cancel" or "Turn on"
   if it is "Turn on" then Ed.PortSwitch true
end Ed.PortMenu

command Ed.PortSwitch pOn
   local tLib, tSaid, tErr
   if pOn then
      if Ed.PortOn() then
         Ed.Status "The AI port is already on, number" && Ed.Port() & "."
         exit Ed.PortSwitch
      end if
      try
         if "LIB_MCP" is not among the lines of the stacksInUse then
            put Ed.Projects() & "/LIB_MCP/livecode/lib_mcp.livecodescript" into tLib
            if there is not a file tLib then
               Ed.Status "The AI port needs LIB_MCP in the folder beside LIB_EMITTERS: https://github.com/OXTBox/LIB_MCP"
               exit Ed.PortSwitch
            end if
            start using stack tLib
         end if
         DevServer.Start kPort, the short name of me
         put the result into tSaid
      catch tErr
         put "The AI port could not start:" && line 1 of tErr into tSaid
      end try
      set the defaultStack to the short name of me
      put Ed.PortOn() into sPortMine
      if sPortMine then
         put "AI port ON, number" && kPort & ". Help > Copy how to connect: paste that to your AI. Windows may ask about network access, sometimes behind other windows." into tSaid
      end if
      Ed.Status tSaid
   else if not Ed.PortOn() then
      Ed.Status "The AI port is off."
   else if sPortMine is true then
      Ed.PortStop
      Ed.Status "AI port off."
   else
      Ed.Status "The AI port (" & Ed.Port() & ") was opened by the program that started this editor: turn it off there."
   end if
end Ed.PortSwitch

-- only the port this editor opened: another program's stays
command Ed.PortStop
   local tErr
   if sPortMine is not true then exit Ed.PortStop
   try
      DevServer.Stop
   catch tErr
   end try
   put false into sPortMine
end Ed.PortStop

function Ed.PortHowTo
   local tFolder
   put Ed.Folder() into tFolder
   if the platform is "Win32" then replace "/" with "\" in tFolder
   return "The Energy Editor is running on this computer and listens on http://127.0.0.1:" & Ed.Port() & cr & \
         "Every request needs the header X-Token: line 1 of C:\LIB_MCP\devtoken_" & Ed.Port() & ".txt" & cr & \
         "POST /run: the body is xTalk lines, run inside the editor. Example:  Ed.Select " & quote & "fire ball" & quote & "  and on the next line  Ed.Fire" & cr & \
         "POST /eval: the body is one expression, the answer its value. Example:  Power.Get(" & quote & "fire ball" & quote & ", " & quote & "cost" & quote & ")" & cr & \
         "GET /snap: a picture of the window, written to C:\LIB_MCP\snap.png" & cr & \
         "The calls, one a line with their meaning:" && tFolder & "\powers\console_words.txt" & cr & \
         "The keys of a power, with their limits:" && tFolder & "\powers\params.tsv"
end Ed.PortHowTo

-- /run and /eval work inside this editor (lib_mcp's own handlers would only reach the libraries)
on DevServer.Exec pCode
   local tErr
   set the defaultStack to the short name of me
   try
      do pCode
      return the result
   catch tErr
      return "ERROR:" & return & tErr
   end try
end DevServer.Exec

function DevServer.Eval pCode
   set the defaultStack to the short name of me
   return value(pCode)
end DevServer.Eval

-------------------------------------------------------------------- mouse

on mouseUp pButton
   local tName, tKey
   put the short name of the target into tName
   put empty into sConDrag
   if the short name of this card is "Duel" then
      Duel.Click tName
      exit mouseUp
   end if
   if the short name of this card is not "Editor" then
      -- the click that opened About is not the one that closes it
      if sAboutAt is a number and the milliseconds - sAboutAt < 300 then exit mouseUp
      Ed.Return
      exit mouseUp
   end if
   -- the console lies over other things: its clicks stop here
   if tName is among the items of "Console,ConBar,ConOut,ConIn,ConClose" then
      if tName is "ConClose" then Ed.Console false
      exit mouseUp
   end if
   if tName begins with "Menu_" then
      Ed.Menu char 6 to -1 of tName
      exit mouseUp
   end if
   if tName begins with "Mode_" then
      Ed.SceneMode (tName is "Mode_SCENE")
      exit mouseUp
   end if
   if tName begins with "Sc_" then
      Ed.SceneClick tName, the long id of the target
      exit mouseUp
   end if
   if tName begins with "TabBtn_" then
      Ed.ShowTab char 8 to -1 of tName
      exit mouseUp
   end if
   if tName begins with "W_" then
      Ed.PickColor char 3 to -1 of tName
      exit mouseUp
   end if
   if tName begins with "B_" then
      Ed.PickList char 3 to -1 of tName
      exit mouseUp
   end if
   if tName begins with "R_" then
      put char 3 to -1 of tName into tKey
      Power.Unset sPower, tKey
      Ed.ShowKey tKey
      Ed.Status tKey && "is back to" && Power.Get(sPower, tKey) && "(from the element / form)"
      exit mouseUp
   end if
   if tName begins with "C_" then
      Ed.Set char 3 to -1 of tName, the hilite of the target
      exit mouseUp
   end if
   if tName begins with "K_" then
      Ed.ReadLocks
      exit mouseUp
   end if
   switch tName
      case "Help"
         put false into sHelpOn
         set the visible of field "Help" to false
         break
      case "PowerList"
         Ed.Select the selectedText of the target
         break
      case "Btn_Fire"
         Ed.Fire empty, false
         break
      case "Btn_Duel"
         go card "Duel"
         break
      case "Btn_Loop"
         Ed.ToggleLoop
         break
      case "Btn_Step"
         Ed.StepOnce
         break
      case "Btn_Clear"
         Emit.Clear
         put empty into sHeld
         put empty into sCastAt
         break
      case "Btn_Dummy"
         Ed.Popup "dummy", "stand" & cr & "walk" & cr & "jump"
         break
      case "Btn_New"
         Ed.NewPower
         break
      case "Btn_Copy"
         Ed.CopyPower
         break
      case "Btn_Delete"
         Ed.DeletePower
         break
      case "Btn_Rename"
         Ed.RenamePower
         break
      case "Btn_Save"
         Ed.SavePower
         break
      case "Btn_Revert"
         Ed.RevertPower
         break
      case "Btn_Export"
         set the clipboardData["text"] to Power.Text(sPower)
         Ed.Status "The power's text is on the clipboard."
         break
      case "Btn_Dice"
         Ed.Dice
         break
      case "Btn_Mutate"
         Ed.Mutate 0.1
         break
      case "Btn_MutateBig"
         Ed.Mutate 0.35
         break
      case "Btn_SnapA"
         put Power.Array(sPower) into sSnapA
         Ed.Status "kept as A"
         break
      case "Btn_SnapB"
         put Power.Array(sPower) into sSnapB
         Ed.Status "kept as B"
         break
      case "Btn_Swap"
         Ed.Swap
         break
      default
         -- a click on the stage fires at that spot
         if the long id of the target contains "group" and the mouseLoc is within the rect of group "Stage" then
            Ed.Fire the mouseLoc, false
         else
            pass mouseUp
         end if
   end switch
end mouseUp

on scrollbarDrag pPos
   local tName, tKey, tInfo, tMin, tMax
   put the short name of the target into tName
   if tName is "Slow" then
      put pPos / 100 into sSlow
      exit scrollbarDrag
   end if
   if tName begins with "Sc_" then
      Ed.SceneDrag tName, pPos
      exit scrollbarDrag
   end if
   if tName is "Distance" then
      put pPos into sDistance
      put sCasterX + sDistance into sDummyHome
      set the loc of field "DummyName" to sDummyHome & comma & (sFloorY + 15)
      Ed.PlacePosts
      exit scrollbarDrag
   end if
   if not (tName begins with "S_") then pass scrollbarDrag
   put char 3 to -1 of tName into tKey
   put Emit.KeyInfo(tKey) into tInfo
   set the itemDel to tab
   put item 3 of tInfo into tMin
   put item 4 of tInfo into tMax
   set the itemDel to comma
   Power.Set sPower, tKey, tMin + pPos / 1000 * (tMax - tMin)
   set the text of field ("N_" & tKey) to Power.Get(sPower, tKey)
   set the textStyle of field ("R_" & tKey) to "bold"
end scrollbarDrag

on returnInField
   if Ed.FieldDone() then exit returnInField
   pass returnInField
end returnInField

on enterInField
   if Ed.FieldDone() then exit enterInField
   pass enterInField
end enterInField

on closeField
   get Ed.FieldDone("left")
   pass closeField
end closeField

-- a typed value: number fields, the seed, the cost table
function Ed.FieldDone
   local tName, tKey, tL, tN
   put the short name of the target into tName
   if tName is "Sc_Cues" then
      -- Return makes a new line here; the sheet is read when the field is left, or by PLAY
      if param(1) is "left" then Ed.SceneRead
      return false
   end if
   if tName is "CostTable" then
      set the itemDel to tab
      repeat for each line tL in the text of the target
         put item 1 of tL into tN
         if not Power.Exists(tN) then next repeat
         Power.Set tN, "cost", item 4 of tL
         Power.Set tN, "cooldown", item 5 of tL
         Power.Set tN, "castTime", item 6 of tL
      end repeat
      set the itemDel to comma
      Ed.FillCostTable
      Ed.ShowKey "cost"
      Ed.ShowKey "cooldown"
      Ed.ShowKey "castTime"
      Ed.Status "cost table read (save each power to keep it)"
      return false
   end if
   if tName begins with "N_" then
      put char 3 to -1 of tName into tKey
      Ed.Set tKey, the text of the target
      focus on nothing
      return true
   end if
   return false
end Ed.FieldDone

on menuPick pItem
   if the short name of the target is not "EdPopup" then pass menuPick
   Ed.Picked sPopupFor, pItem
end menuPick

-------------------------------------------------------------------- menus and pickers

-- a popup menu's text: white in OXT-Beyond, black in LiveCode (owner, 12 Dec 2026; its background is not ours).
-- Asked just before every popup command, so a built app gets the colour of the engine it runs in.
function Ed.MenuInk
   local tErr
   try
      if the version contains "Beyond" then return "255,255,255"
   catch tErr
      -- the Python window has no "the version"
   end try
   return "0,0,0"
end Ed.MenuInk

command Ed.Popup pFor, pItems
   put pFor into sPopupFor
   set the text of button "EdPopup" to pItems
   set the foregroundColor of button "EdPopup" to Ed.MenuInk()
   popup button "EdPopup" at the mouseLoc
end Ed.Popup

command Ed.Menu pMenu
   local tItems, tE
   switch pMenu
      case "Power"
         Ed.Popup "power", "New..." & cr & "Copy" & cr & "Rename..." & cr & "Delete" & cr & "-" & cr & "Save" & cr & "Revert" & cr & "Copy text" & cr & "-" & cr & "Reload all"
         break
      case "Element"
         repeat for each item tE in Emit.Elements()
            if tE is Power.Get(sPower, "element") then
               put "!c" & tE & cr after tItems
            else
               put tE & cr after tItems
            end if
         end repeat
         Ed.Popup "element", tItems
         break
      case "Form"
         repeat for each item tE in Emit.Forms()
            if tE is Power.Get(sPower, "form") then
               put "!c" & tE & cr after tItems
            else
               put tE & cr after tItems
            end if
         end repeat
         Ed.Popup "form", tItems
         break
      case "View"
         -- never a "/" in a menu line: xTalk takes what follows it for a shortcut key, and cuts it off
         put "Grid" into tItems
         if the visible of graphic "Grid" of card "Editor" then put "!c" before tItems
         put cr after tItems
         if Ed.ConsoleShown() then put "!c" after tItems
         put "Console" & cr & "-" after tItems
         Ed.Popup "view", tItems & cr & "Dummy: stand" & cr & "Dummy: walk" & cr & "Dummy: jump" & cr & "-" & cr & "Duel" & cr & "About"
         break
      case "Help"
         put "Keys" & cr & "-" & cr into tItems
         if Ed.PortOn() then
            put "!cAI port" & cr & "Copy how to connect" after tItems
         else
            put "AI port" after tItems
         end if
         Ed.Popup "help", tItems & cr & "-" & cr & "About"
         break
   end switch
end Ed.Menu

command Ed.PickList pKey
   local tInfo, tKind, tItems
   if pKey is "element" then
      Ed.Menu "Element"
      exit Ed.PickList
   end if
   if pKey is "form" then
      Ed.Menu "Form"
      exit Ed.PickList
   end if
   put Emit.KeyInfo(pKey) into tInfo
   set the itemDel to tab
   put item 2 of tInfo into tKind
   set the itemDel to comma
   if tKind is "power" then
      put "none" & cr & Power.List() into tItems
   else
      put char 6 to -1 of tKind into tItems
      replace "|" with cr in tItems
   end if
   Ed.Popup "key:" & pKey, tItems
end Ed.PickList

command Ed.PickColor pKey
   local tC
   put Emit.RGB(Power.Get(sPower, pKey)) into tC
   answer color with tC
   if it is empty then exit Ed.PickColor
   Ed.Set pKey, Ed.Hex(it)
end Ed.PickColor

function Ed.Hex pRGB
   local tOut, i, tH
   put "#" into tOut
   repeat with i = 1 to 3
      put baseConvert(item i of pRGB, 10, 16) into tH
      if the number of chars of tH < 2 then put "0" before tH
      put tH after tOut
   end repeat
   return tOut
end Ed.Hex

command Ed.Picked pFor, pItem
   switch pFor
      case "power"
         switch pItem
            case "New..."
               Ed.NewPower
               break
            case "Copy"
               Ed.CopyPower
               break
            case "Rename..."
               Ed.RenamePower
               break
            case "Delete"
               Ed.DeletePower
               break
            case "Save"
               Ed.SavePower
               break
            case "Revert"
               Ed.RevertPower
               break
            case "Copy text"
               set the clipboardData["text"] to Power.Text(sPower)
               Ed.Status "The power's text is on the clipboard."
               break
            case "Reload all"
               Emit.LoadAll sUserFolder
               Ed.FillList
               Ed.Select sPower
               break
         end switch
         break
      case "element"
         Power.Set sPower, "element", pItem
         Ed.ShowPower
         Ed.FillCostTable
         break
      case "form"
         Power.Set sPower, "form", pItem
         Ed.ShowPower
         Ed.FillCostTable
         break
      case "dummy"
         put pItem into sDummyMode
         set the label of button "Btn_Dummy" to "DUMMY:" && pItem
         break
      case "view"
         switch pItem
            case "Grid"
               set the visible of graphic "Grid" of card "Editor" to not (the visible of graphic "Grid" of card "Editor")
               break
            case "Console"
               Ed.Console
               break
            case "Dummy: stand"
               Ed.Picked "dummy", "stand"
               break
            case "Dummy: walk"
               Ed.Picked "dummy", "walk"
               break
            case "Dummy: jump"
               Ed.Picked "dummy", "jump"
               break
            case "Duel"
               go card "Duel"
               break
            case "About"
               go card "About"
               break
         end switch
         break
      case "help"
         switch pItem
            case "Keys"
               put true into sHelpOn
               set the visible of field "Help" to true
               break
            case "AI port"
               Ed.PortMenu
               break
            case "Copy how to connect"
               set the clipboardData["text"] to Ed.PortHowTo()
               Ed.Status "How to connect is on the clipboard: paste it to your AI."
               break
            case "About"
               go card "About"
               break
         end switch
         break
      default
         if pFor begins with "key:" then Ed.Set char 5 to -1 of pFor, pItem
   end switch
end Ed.Picked

-------------------------------------------------------------------- power commands

command Ed.NewPower
   local tName
   ask "Name of the new power (it starts as" && Power.Get(sPower, "element") && Power.Get(sPower, "form") & "):" with "my power"
   put Ed.CleanName(it) into tName
   if tName is empty then exit Ed.NewPower
   if Power.Exists(tName) then
      answer "There is already a power called" && tName & "."
      exit Ed.NewPower
   end if
   Power.Make tName, Power.Get(sPower, "element"), Power.Get(sPower, "form")
   Ed.FillList
   Ed.Select tName
end Ed.NewPower

command Ed.CopyPower
   local tName, i
   put 2 into i
   repeat while Power.Exists(sPower && i)
      add 1 to i
   end repeat
   put sPower && i into tName
   Power.Copy sPower, tName
   Ed.FillList
   Ed.Select tName
end Ed.CopyPower

-- a name as one line of ordinary characters: it is also a menu line, a line in the power's file and the file's name
function Ed.CleanName pName
   local tC, tOut
   repeat for each char tC in pName
      if charToNum(tC) >= 32 and tC is not in ("/\:*?<>|;!()&" & quote) then put tC after tOut
   end repeat
   return char 1 to 40 of (word 1 to -1 of tOut)
end Ed.CleanName

command Ed.RenamePower
   local tName, tOld
   put sPower into tOld
   ask "New name for" && tOld & ":" with tOld
   put Ed.CleanName(it) into tName
   if tName is empty or tName is tOld then exit Ed.RenamePower
   if Power.Exists(tName) then
      answer "There is already a power called" && tName & "."
      exit Ed.RenamePower
   end if
   Power.Copy tOld, tName
   Power.Delete tOld
   Ed.FillList
   Ed.Select tName
   Ed.Status "Renamed. Save it to keep the new name (the old file stays where it was)."
end Ed.RenamePower

-- forgets the power; a saved file of yours moves to Powers/deleted (never thrown away)
command Ed.DeletePower
   local tName, tFile
   put sPower into tName
   answer "Delete" && tName & "?" with "Cancel" or "Delete"
   if it is not "Delete" then exit Ed.DeletePower
   put sUserFolder & "/" & Power.FileName(tName) into tFile
   if there is a file tFile then
      if there is not a folder (sUserFolder & "/deleted") then create folder (sUserFolder & "/deleted")
      rename file tFile to sUserFolder & "/deleted/" & Power.FileName(tName)
   end if
   Power.Delete tName
   Ed.FillList
   Ed.Select line 1 of Power.List()
   Ed.Status tName && "deleted (shipped powers come back on Reload all)."
end Ed.DeletePower

command Ed.SavePower
   Power.Save sPower, sUserFolder
   if the result is empty then
      Ed.Status "Saved" && sPower && "to" && sUserFolder
   else
      Ed.Status "Could not save:" && the result
   end if
end Ed.SavePower

command Ed.RevertPower
   local tFile
   put sUserFolder & "/" & Power.FileName(sPower) into tFile
   if there is not a file tFile then put Emit.Folder() & "/powers/" & Power.FileName(sPower) into tFile
   if there is not a file tFile then
      Ed.Status "No file for" && sPower && "yet."
      exit Ed.RevertPower
   end if
   get Power.LoadText(textDecode(URL ("binfile:" & tFile), "UTF-8"))
   Ed.ShowPower
   Ed.FillCostTable
   Ed.Status "Read back from" && tFile
end Ed.RevertPower

command Ed.Dice
   Power.Set sPower, "seed", random(2147483000)
   Ed.ShowKey "seed"
   Ed.Status "new seed: a new shape with the same numbers"
end Ed.Dice

command Ed.ReadLocks
   local tK
   put empty into sLocks
   repeat for each line tK in Emit.Keys()
      if there is a button ("K_" & tK) and the hilite of button ("K_" & tK) then put tK & comma after sLocks
   end repeat
end Ed.ReadLocks

command Ed.Mutate pAmount
   Ed.ReadLocks
   Power.Mutate sPower, pAmount, sLocks
   Ed.ShowPower
   Ed.Status "mutated (" & round(pAmount * 100) & "% of each range, locked rows kept). A / B keep versions to compare."
end Ed.Mutate

command Ed.Swap
   if sSnapA is not an array or sSnapB is not an array then
      Ed.Status "Keep a version as A and another as B first."
      exit Ed.Swap
   end if
   if sShowing is "A" then
      Power.SetArray sPower, sSnapB
      put "B" into sShowing
   else
      Power.SetArray sPower, sSnapA
      put "A" into sShowing
   end if
   Ed.ShowPower
   Ed.Status "showing" && sShowing
end Ed.Swap
