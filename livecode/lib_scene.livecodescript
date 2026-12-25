script "lib_scene"
######################################################################################
## LIB_EMITTERS  lib_scene  (Friday, December 25, 2026, Claude Opus, from the owner's note)
## Scenes: stick figures and their things act out a cue sheet (scenes/*.scene.txt), one cue a
## line, in the same columns as the .seq files of LIB_GAMES:
##     when | who | does | settings | what
## Everything is worked out from the time alone (Act.At, Act.Thing): so pause, one frame, and
## dragging through the scene all work. Guide: scenes/README.md.
##
##   Data     Act.LoadPoses / Act.Pose / Act.SetPose     (scenes/poses.txt: name, ten angles)
##   Scene    Act.Load / Act.Errors / Act.Length / Act.At / Act.Thing / Act.Saying   no objects: runs headless
##   Playing  Act.Begin / Act.Play / Act.Stop / Act.Seek / Act.Frame / Act.End       draws in one group
##
## Prefix Act., because Scene. belongs to the engines. Uses Fig.* and Emit.* of lib_emitters.
######################################################################################

constant kDeg = 0.017453292519943
constant kFigH = 110
constant kStride = 74          -- px walked in one full step cycle
constant kVerbs = "place,walk,slide,turn,pose,leap,bounce,say,hold,fall,take,title,fx,wait"

-- data
local sPose, sPoseNames
-- the scene: sCue (every cue), sSeg (what each actor or thing does, in order of time)
local sCue, sCues, sSeg, sActors, sThings, sColor, sLong, sErrors, sW, sFloor
-- playing
local sNow, sPlaying, sLooping, sGroup, sLeft, sFloorY, sMade, sPreview, sHidden, sNote

-------------------------------------------------------------------- DATA: poses

-- name <tab> ten angles: lean, back arm upper + fore, front arm upper + fore, back leg thigh +
-- shin, front leg thigh + shin, head (+ looks down). Limbs: 0 hangs, 90 forward, 180 up.
command Act.LoadPoses pText
   local tL
   set the itemDel to tab
   repeat for each line tL in pText
      if tL is empty or char 1 of tL is "#" then next repeat
      if item 1 of tL is not among the lines of sPoseNames then put item 1 of tL & cr after sPoseNames
      put item 2 of tL into sPose[item 1 of tL]
   end repeat
end Act.LoadPoses

function Act.Poses
   local tN
   put sPoseNames into tN
   if the last char of tN is cr then delete the last char of tN
   return tN
end Act.Poses

-- a pose's ten angles; a name that is not in the file may be one of Fig.Pose
function Act.Pose pName
   if sPose[pName] is not empty then return sPose[pName]
   return Fig.Pose(pName) & ",0"
end Act.Pose

function Act.HasPose pName
   return sPose[pName] is not empty or pName is among the items of Fig.Poses()
end Act.HasPose

command Act.SetPose pName, pAngles
   if pName is not among the lines of sPoseNames then put pName & cr after sPoseNames
   put pAngles into sPose[pName]
end Act.SetPose

function Act.PosesText
   local tOut, tN
   put "# Poses for scenes: name <tab> lean, back arm upper, back arm fore, front arm upper, front arm fore," & cr into tOut
   put "# back thigh, back shin, front thigh, front shin, head. Limbs: 0 hangs, 90 forward, 180 up. Lean and head: + is forward." & cr after tOut
   repeat for each line tN in sPoseNames
      put tN & tab & sPose[tN] & cr after tOut
   end repeat
   return tOut
end Act.PosesText

-------------------------------------------------------------------- MATH

function Act.Ease pKind, pU
   local tU
   put max(0, min(1, pU)) into tU
   switch pKind
      case "linear"
         return tU
      case "in"
         return tU * tU
      case "out"
         return 1 - (1 - tU) * (1 - tU)
      case "over"
         -- past the end and back
         return 1 + 2.7 * (tU - 1) ^ 3 + 1.7 * (tU - 1) ^ 2
      case "bounce"
         if tU < 0.3636 then return 7.5625 * tU * tU
         if tU < 0.7273 then return 7.5625 * (tU - 0.5455) ^ 2 + 0.75
         if tU < 0.9091 then return 7.5625 * (tU - 0.8182) ^ 2 + 0.9375
         return min(1, 7.5625 * (tU - 0.9545) ^ 2 + 0.9844)
      default
         return tU * tU * (3 - 2 * tU)
   end switch
end Act.Ease

private function actPart pT, pFrom, pTo
   if pTo <= pFrom then return 1
   return max(0, min(1, (pT - pFrom) / (pTo - pFrom)))
end actPart

private function actLerp pA, pB, pU
   local i, tOut
   repeat with i = 1 to 10
      put round(item i of pA + (item i of pB - item i of pA) * pU, 2) & comma after tOut
   end repeat
   delete the last char of tOut
   return tOut
end actLerp

-- the arms, lean and head of one pose on the legs of another
private function actArms pLegs, pArms
   return item 1 to 5 of pArms & comma & item 6 to 9 of pLegs & comma & item 10 of pArms
end actArms

private function actTurnPoint pPt, pCX, pCY, pDeg
   local tS, tC, tDX, tDY
   put sin(pDeg * kDeg) into tS
   put cos(pDeg * kDeg) into tC
   put item 1 of pPt - pCX into tDX
   put item 2 of pPt - pCY into tDY
   return round(pCX + tDX * tC - tDY * tS) & comma & round(pCY + tDX * tS + tDY * tC)
end actTurnPoint

private function actTurnAll pPts, pCX, pCY, pDeg
   local tOut, tL
   repeat for each line tL in pPts
      if tL is empty then
         put cr after tOut
      else
         put actTurnPoint(tL, pCX, pCY, pDeg) & cr after tOut
      end if
   end repeat
   delete the last char of tOut
   return tOut
end actTurnAll

-------------------------------------------------------------------- THE CUE SHEET

private function actTrim pText
   return word 1 to -1 of pText
end actTrim

-- "to=304; dur=4; arms=phone" -> an array; a bare word means yes
private function actSettings pText
   local tA, tPart, tAt
   set the itemDel to ";"
   repeat for each item tPart in pText
      put actTrim(tPart) into tPart
      if tPart is empty then next repeat
      put offset("=", tPart) into tAt
      if tAt = 0 then
         put "yes" into tA[tPart]
      else
         put actTrim(char tAt + 1 to -1 of tPart) into tA[actTrim(char 1 to tAt - 1 of tPart)]
      end if
   end repeat
   return tA
end actSettings

private function actNum pValue, pElse
   if pValue is a number then return pValue
   return pElse
end actNum

private command actError pLine, pText
   put "line" && pLine & ":" && pText & cr after sErrors
end actError

-- read a cue sheet. pWidth = the stage's width (x in a scene runs from 0 to it). The result:
-- empty, or what is wrong, a line each. Lines that are wrong are left out, the rest plays.
command Act.Load pText, pWidth
   local tL, tN, tWhen, tWho, tDoes, tSet, tT0, tT1, tBeat, tBeatEnd, tOne, tOrder, tK, tI, tD
   put empty into sCue
   put empty into sCues
   put empty into sSeg
   put empty into sActors
   put empty into sThings
   put empty into sColor
   put empty into sErrors
   put 0 into sLong
   put actNum(pWidth, 640) into sW
   put 1000 into sFloor
   put 0 into tN
   put 0 into tBeat
   put 0 into tBeatEnd
   put 0 into tI
   repeat for each line tL in pText
      add 1 to tN
      if actTrim(tL) is empty or char 1 of tL is "#" then next repeat
      set the itemDel to "|"
      put actTrim(item 1 of tL) into tWhen
      put actTrim(item 2 of tL) into tWho
      put actTrim(item 3 of tL) into tDoes
      put actSettings(item 4 of tL) into tSet
      if tWhen is "when" then next repeat
      if tDoes is not among the items of replaceText(kVerbs, ",", "|") then
         actError tN, "nobody can" && quote & tDoes & quote & ". They can:" && replaceText(kVerbs, ",", ", ")
         next repeat
      end if
      -- when: seconds | +seconds after the beat above has ended | with | with +seconds
      if tWhen is empty or tWhen is "with" then
         put tBeat into tT0
      else if tWhen begins with "with" then
         put tBeat + actNum(char 2 to -1 of word 2 of tWhen, 0) into tT0
      else if tWhen begins with "+" then
         put tBeatEnd + actNum(char 2 to -1 of tWhen, 0) into tT0
         put tT0 into tBeat
      else if tWhen is a number then
         put tWhen into tT0
         put tT0 into tBeat
      else
         actError tN, "when is" && quote & tWhen & quote & "?"
         next repeat
      end if
      if tWhen is a number or tWhen begins with "+" then put tT0 into tBeatEnd
      put actNum(tSet["dur"], actDur(tDoes)) into tD
      set the itemDel to comma
      repeat for each item tOne in tWho
         put actTrim(tOne) into tOne
         if tDoes is "walk" and tSet["dur"] is empty then put empty into tD
         add 1 to tI
         put tOne into sCue[tI]["who"]
         put tDoes into sCue[tI]["does"]
         put tSet into sCue[tI]["set"]
         put tN into sCue[tI]["line"]
         put tT0 into sCue[tI]["t0"]
         put actTrim(actNote(tL)) into sCue[tI]["what"]
         put tT0 & comma & tI & cr after tOrder
         if tD is empty then put actWalkTime(tOne, tT0, tSet, tOrder) into tD
         put tT0 + tD into tT1
         put tT1 into sCue[tI]["t1"]
         if tT1 > tBeatEnd then put tT1 into tBeatEnd
         if tT1 > sLong then put tT1 into sLong
      end repeat
   end repeat
   set the itemDel to comma
   sort lines of tOrder numeric by item 1 of each
   -- in order of time: every cue starts from what the ones before it left
   repeat for each line tK in tOrder
      if tK is empty then next repeat
      put item 2 of tK & cr after sCues
      actPut item 2 of tK
   end repeat
   if the last char of sErrors is cr then delete the last char of sErrors
   return sErrors
end Act.Load

private function actNote pLine
   set the itemDel to "|"
   return item 5 to -1 of pLine
end actNote

private function actDur pDoes
   switch pDoes
      case "pose"
      case "slide"
      case "take"
         return 0.3
      case "leap"
         return 0.9
      case "fall"
         return 0.8
      case "say"
      case "title"
         return 1.5
      case "bounce"
         return 2
      case "wait"
         return 1
   end switch
   return 0
end actDur

-- a walk without dur: from where the cue before left them, 75 px a second (or speed=)
private function actWalkTime pWho, pT0, pSet, pOrder
   local tL, tX, tC
   put 0 into tX
   set the itemDel to comma
   repeat for each line tL in pOrder
      put item 2 of tL into tC
      if tC is empty or sCue[tC]["who"] is not pWho or item 1 of tL > pT0 then next repeat
      if sCue[tC]["set"]["x"] is a number then put sCue[tC]["set"]["x"] into tX
      if sCue[tC]["set"]["to"] is a number and sCue[tC]["t1"] is a number then put sCue[tC]["set"]["to"] into tX
   end repeat
   return abs(actNum(pSet["to"], tX) - tX) / max(5, actNum(pSet["speed"], 75))
end actWalkTime

-- one more piece on somebody's track (x, face, pose, air, wave, say, place)
private command actSeg pWho, pTrack, pT0, pT1, pA
   local tN
   put actNum(sSeg[pWho][pTrack]["n"], 0) + 1 into tN
   put tN into sSeg[pWho][pTrack]["n"]
   put pT0 into pA["t0"]
   put pT1 into pA["t1"]
   put pA into sSeg[pWho][pTrack][tN]
end actSeg

private command actPut pCue
   local tC, tWho, tSet, tT0, tT1, tA, tX, tState, tN, tLine
   put sCue[pCue] into tC
   put tC["who"] into tWho
   put tC["set"] into tSet
   put tC["t0"] into tT0
   put tC["t1"] into tT1
   put tC["line"] into tLine
   -- poses asked for must exist
   repeat for each item tN in "pose,arms,low,land"
      if tSet[tN] is not empty and tC["does"] is not "say" and not Act.HasPose(tSet[tN]) then
         actError tLine, "no pose" && quote & tSet[tN] & quote
         exit actPut
      end if
   end repeat
   if tC["does"] is among the items of "walk,slide,turn,pose,leap,bounce" and tWho is not among the lines of sActors then
      actError tLine, tWho && "is not on the stage yet (place comes first)"
      exit actPut
   end if
   if tC["does"] is among the items of "hold,take" and tSet["by"] is not among the lines of sActors then
      actError tLine, quote & tSet["by"] & quote && "is not on the stage yet: by= wants a figure"
      exit actPut
   end if
   if tC["does"] is among the items of "fall,take" and tWho is not among the lines of sThings then
      actError tLine, tWho && "is in nobody's hand yet (hold comes first)"
      exit actPut
   end if
   switch tC["does"]
      case "place"
         if tWho is not among the lines of sActors then put tWho & cr after sActors
         if tSet["color"] is not empty then put tSet["color"] into sColor[tWho]
         put actNum(tSet["x"], 0) into tA["from"]
         put tA["from"] into tA["to"]
         actSeg tWho, "x", tT0, tT0, tA
         put empty into tA
         put actFace(tSet["face"], 1) into tA["face"]
         actSeg tWho, "face", tT0, tT0, tA
         put empty into tA
         put Act.Pose(actWord(tSet["pose"], "stand")) into tA["to"]
         put tA["to"] into tA["from"]
         actSeg tWho, "pose", tT0, tT0, tA
         break
      case "walk"
      case "slide"
         put Act.At(tWho, tT0) into tState
         put tState["x"] into tA["from"]
         put actNum(tSet["to"], tState["x"]) into tA["to"]
         put tSet["ease"] into tA["ease"]
         if tC["does"] is "walk" and tA["ease"] is empty then put "linear" into tA["ease"]
         if tC["does"] is "slide" and tA["ease"] is empty then put "out" into tA["ease"]
         actSeg tWho, "x", tT0, tT1, tA
         if tC["does"] is "slide" then break
         if tA["to"] is not tA["from"] and tSet["face"] is not "keep" then
            put empty into tX
            if tA["to"] > tA["from"] then
               put 1 into tX["face"]
            else
               put -1 into tX["face"]
            end if
            actSeg tWho, "face", tT0, tT0, tX
         end if
         put tState["angles"] into tA["from"]
         put tState["x"] into tA["x0"]
         put "walk" into tA["kind"]
         put Act.Pose(actWord(tSet["arms"], "stand")) into tA["arms"]
         put (tSet["arms"] is not empty) into tA["carry"]
         actSeg tWho, "pose", tT0, tT1, tA
         break
      case "turn"
         put Act.At(tWho, tT0) into tState
         put actFace(tSet["face"], -(tState["face"])) into tA["face"]
         actSeg tWho, "face", tT0, tT0, tA
         break
      case "pose"
         put Act.At(tWho, tT0) into tState
         put tState["still"] into tA["from"]
         put Act.Pose(actWord(tSet["pose"], "stand")) into tA["to"]
         put tSet["ease"] into tA["ease"]
         actSeg tWho, "pose", tT0, tT1, tA
         break
      case "leap"
         put Act.At(tWho, tT0) into tState
         put tState["x"] into tA["from"]
         put actNum(tSet["to"], tState["x"]) into tA["to"]
         put "linear" into tA["ease"]
         actSeg tWho, "x", tT0, tT1, tA
         put empty into tA
         put actNum(tSet["height"], 80) into tA["height"]
         put actNum(tSet["spin"], 0) into tA["spin"]
         actSeg tWho, "air", tT0, tT1, tA
         put empty into tA
         put tState["still"] into tA["from"]
         put Act.Pose(actWord(tSet["pose"], "jump")) into tA["to"]
         actSeg tWho, "pose", tT0, tT0 + (tT1 - tT0) * 0.3, tA
         if tSet["land"] is not empty then
            put tA["to"] into tA["from"]
            put Act.Pose(tSet["land"]) into tA["to"]
            actSeg tWho, "pose", tT0 + (tT1 - tT0) * 0.72, tT1, tA
         end if
         break
      case "bounce"
         put Act.Pose(actWord(tSet["low"], "crouch")) into tA["low"]
         put actNum(tSet["rate"], 1.6) into tA["rate"]
         put actNum(tSet["amount"], 1) into tA["amount"]
         actSeg tWho, "wave", tT0, tT1, tA
         break
      case "say"
      case "title"
         put tSet["text"] into tA["text"]
         actSeg tWho, "say", tT0, tT1, tA
         break
      case "hold"
         if tWho is not among the lines of sThings then put tWho & cr after sThings
         if tSet["color"] is not empty then put tSet["color"] into sColor[tWho]
         put "hold" into tA["kind"]
         put tSet["by"] into tA["by"]
         put actWord(tSet["hand"], "front") into tA["hand"]
         actSeg tWho, "place", tT0, tT0, tA
         break
      case "fall"
         put Act.Thing(tWho, tT0) into tState
         put "fall" into tA["kind"]
         put tState["x"] into tA["x0"]
         put tState["y"] into tA["y0"]
         put tState["turn"] into tA["r0"]
         put actNum(tSet["to"], tState["x"]) into tA["x1"]
         actSeg tWho, "place", tT0, tT1, tA
         break
      case "take"
         put Act.Thing(tWho, tT0) into tState
         put "take" into tA["kind"]
         put tState["x"] into tA["x0"]
         put tState["y"] into tA["y0"]
         put tState["turn"] into tA["r0"]
         put tSet["by"] into tA["by"]
         put actWord(tSet["hand"], "front") into tA["hand"]
         actSeg tWho, "place", tT0, tT1, tA
         break
   end switch
end actPut

private function actWord pValue, pElse
   if pValue is empty then return pElse
   return pValue
end actWord

private function actFace pWord, pElse
   if pWord is "right" then return 1
   if pWord is "left" then return -1
   return pElse
end actFace

function Act.Errors
   return sErrors
end Act.Errors

function Act.Length
   return actNum(sLong, 0)
end Act.Length

function Act.Actors
   return word 1 to -1 of sActors
end Act.Actors

function Act.Things
   return word 1 to -1 of sThings
end Act.Things

-- the last line with a note that has started: its number and its note
function Act.CueAt pT
   local tI, tFound
   repeat for each line tI in sCues
      if sCue[tI]["t0"] > pT + 0.0005 then exit repeat
      if sCue[tI]["what"] is not empty then put tI into tFound
   end repeat
   if tFound is empty then return empty
   return sCue[tFound]["line"] & tab & sCue[tFound]["what"]
end Act.CueAt

-- when does the cue on this line of the sheet start? empty: no cue there
function Act.LineTime pLine
   local tI
   repeat for each line tI in sCues
      if sCue[tI]["line"] is pLine then return sCue[tI]["t0"]
   end repeat
   return empty
end Act.LineTime

-------------------------------------------------------------------- STATE AT A TIME

-- the last piece of a track that has started, or 0
private function actFind pWho, pTrack, pT
   local i, tFound
   put 0 into tFound
   repeat with i = 1 to actNum(sSeg[pWho][pTrack]["n"], 0)
      if sSeg[pWho][pTrack][i]["t0"] <= pT + 0.0005 then put i into tFound
   end repeat
   return tFound
end actFind

-- an actor at a time: x, face (1 right, -1 left), lift, spin, angles; still = the angles
-- without the bounce
function Act.At pWho, pT
   local tOut, i, tS, tU, tWalk, tPhase
   put 0 into tOut["x"]
   put 1 into tOut["face"]
   put 0 into tOut["lift"]
   put 0 into tOut["spin"]
   put false into tOut["here"]
   put actFind(pWho, "x", pT) into i
   if i > 0 then
      put sSeg[pWho]["x"][i] into tS
      put tS["from"] + (tS["to"] - tS["from"]) * Act.Ease(tS["ease"], actPart(pT, tS["t0"], tS["t1"])) into tOut["x"]
      put true into tOut["here"]
   end if
   put actFind(pWho, "face", pT) into i
   if i > 0 then put sSeg[pWho]["face"][i]["face"] into tOut["face"]
   put actFind(pWho, "air", pT) into i
   if i > 0 then
      put sSeg[pWho]["air"][i] into tS
      if pT < tS["t1"] then
         put actPart(pT, tS["t0"], tS["t1"]) into tU
         put tS["height"] * 4 * tU * (1 - tU) into tOut["lift"]
         put tS["spin"] * Act.Ease("smooth", tU) into tOut["spin"]
      end if
   end if
   -- the angles
   put actFind(pWho, "pose", pT) into i
   if i = 0 then
      put Act.Pose("stand") into tOut["angles"]
   else
      put sSeg[pWho]["pose"][i] into tS
      if tS["kind"] is "walk" then
         put abs(tOut["x"] - tS["x0"]) / kStride into tPhase
         put Fig.Walk(tPhase) & ",0" into tWalk
         if tS["carry"] is true then put actArms(tWalk, tS["arms"]) into tWalk
         put actLerp(tS["from"], tWalk, actPart(pT, tS["t0"], tS["t0"] + 0.18)) into tOut["angles"]
         -- the walk is over: the feet come together
         if pT > tS["t1"] then
            put Act.Pose("stand") into tWalk
            if tS["carry"] is true then put actArms(tWalk, tS["arms"]) into tWalk
            put actLerp(tOut["angles"], tWalk, Act.Ease("smooth", actPart(pT, tS["t1"], tS["t1"] + 0.25))) into tOut["angles"]
         end if
      else
         put actLerp(tS["from"], tS["to"], Act.Ease(tS["ease"], actPart(pT, tS["t0"], tS["t1"]))) into tOut["angles"]
      end if
   end if
   put tOut["angles"] into tOut["still"]
   -- a bounce on top: down to the low pose and up again
   put actFind(pWho, "wave", pT) into i
   if i > 0 then
      put sSeg[pWho]["wave"][i] into tS
      if pT < tS["t1"] then
         put (1 - cos((pT - tS["t0"]) * tS["rate"] * 360 * kDeg)) / 2 * tS["amount"] into tU
         put actLerp(tOut["angles"], tS["low"], tU) into tOut["angles"]
      end if
   end if
   return tOut
end Act.At

-- an actor's lines, as Fig.Points gives them, with the head bent and the whole turned in a
-- leap. pLeft + the scene's x = the place on the card.
function Act.Figure pState, pLeft, pFloorY
   local tFig, tX, tNeck, tHead, tLines, i, tCX, tCY, tPts, tFrom, tK
   put pLeft + pState["x"] into tX
   put Fig.Points(item 1 to 9 of pState["angles"], tX, pFloorY, kFigH, pState["face"], pState["lift"]) into tFig
   put tFig["pts"] into tPts
   -- the lines are: 5 legs, gap, 2 body, gap, 5 arms, gap, the head's ring
   put line 8 of tPts into tNeck
   if item 10 of pState["angles"] is not 0 then
      put line 16 to -1 of tPts into tHead
      put actTurnAll(tHead, item 1 of tNeck, item 2 of tNeck, item 10 of pState["angles"] * pState["face"]) into tHead
      put line 1 to 15 of tPts & cr & tHead into tPts
      put actTurnPoint(tFig["head"], item 1 of tNeck, item 2 of tNeck, item 10 of pState["angles"] * pState["face"]) into tFig["head"]
   end if
   put line 10 of tPts into tFig["backHand"]
   if pState["spin"] is not 0 then
      put item 1 of tFig["chest"] into tCX
      put item 2 of tFig["chest"] into tCY
      put actTurnAll(tPts, tCX, tCY, pState["spin"] * pState["face"]) into tPts
      repeat for each item tK in "hand,backHand,head"
         put actTurnPoint(tFig[tK], tCX, tCY, pState["spin"] * pState["face"]) into tFig[tK]
      end repeat
   end if
   put tPts into tFig["pts"]
   return tFig
end Act.Figure

-- where a figure's hand is (x in the scene, y above the floor as a minus number)
private function actHand pWho, pHand, pT
   local tState, tFig, tP
   put Act.At(pWho, pT) into tState
   put Act.Figure(tState, 0, 0) into tFig
   if pHand is "back" then
      put tFig["backHand"] into tP
   else
      put tFig["hand"] into tP
   end if
   return tP & comma & (tState["face"] * 18 + tState["spin"] * tState["face"])
end actHand

-- a thing at a time: x, y (0 is the floor, up is minus), turn in degrees, by = who has it
function Act.Thing pName, pT
   local tOut, i, tS, tU, tP
   put 0 into tOut["x"]
   put 0 into tOut["y"]
   put 0 into tOut["turn"]
   put false into tOut["here"]
   put actFind(pName, "place", pT) into i
   if i = 0 then return tOut
   put true into tOut["here"]
   put sSeg[pName]["place"][i] into tS
   put actPart(pT, tS["t0"], tS["t1"]) into tU
   if tS["kind"] is "fall" then
      put tS["x0"] + (tS["x1"] - tS["x0"]) * Act.Ease("out", tU) into tOut["x"]
      put tS["y0"] + (-3 - tS["y0"]) * Act.Ease("bounce", tU) into tOut["y"]
      put tS["r0"] + (450 - tS["r0"]) * Act.Ease("out", tU) into tOut["turn"]
      return tOut
   end if
   put tS["by"] into tOut["by"]
   put actHand(tS["by"], tS["hand"], pT) into tP
   if tS["kind"] is "take" and tU < 1 then
      put Act.Ease("smooth", tU) into tU
      put tS["x0"] + (item 1 of tP - tS["x0"]) * tU into tOut["x"]
      put tS["y0"] + (item 2 of tP - tS["y0"]) * tU into tOut["y"]
      put tS["r0"] mod 360 + (item 3 of tP - tS["r0"] mod 360) * tU into tOut["turn"]
      return tOut
   end if
   put item 1 of tP into tOut["x"]
   put item 2 of tP into tOut["y"]
   put item 3 of tP into tOut["turn"]
   return tOut
end Act.Thing

-- what somebody says at a time (or the title over the stage: who = stage)
function Act.Saying pWho, pT
   local i
   put actFind(pWho, "say", pT) into i
   if i = 0 then return empty
   if pT >= sSeg[pWho]["say"][i]["t1"] then return empty
   return sSeg[pWho]["say"][i]["text"]
end Act.Saying

function Act.Color pWho
   if sColor[pWho] is not empty then return Emit.RGB(sColor[pWho])
   switch pWho
      case "PROMPT"
         return "0,230,255"
      case "GLAZE"
         return "255,70,220"
      case "PROBE"
         return "255,160,60"
   end switch
   return "230,230,235"
end Act.Color

-------------------------------------------------------------------- PLAYING: draws in one group

-- take the stage: pGroup is a group on this card, pHide the names of what is put away meanwhile
command Act.Begin pGroup, pLeft, pFloorY, pHide
   local tN
   put pGroup into sGroup
   put pLeft into sLeft
   put pFloorY into sFloorY
   put empty into sHidden
   repeat for each item tN in pHide
      if there is a control tN and the visible of control tN then
         set the visible of control tN to false
         put tN & cr after sHidden
      end if
   end repeat
   put 0 into sNow
   put false into sPlaying
   put empty into sPreview
end Act.Begin

-- give the stage back
command Act.End
   local tN
   put false into sPlaying
   put empty into sPreview
   actClean
   repeat for each line tN in sHidden
      if tN is not empty and there is a control tN then set the visible of control tN to true
   end repeat
   put empty into sHidden
   put empty into sGroup
end Act.End

private command actClean
   local tN
   repeat for each line tN in sMade
      if tN is not empty and there is a control tN then delete control tN
   end repeat
   put empty into sMade
end actClean

command Act.Play
   if sNow >= Act.Length() then put 0 into sNow
   if sNow = 0 then put -0.001 into sNow
   put empty into sPreview
   put true into sPlaying
end Act.Play

command Act.Stop
   put false into sPlaying
end Act.Stop

command Act.Loop pOn
   put pOn is true into sLooping
end Act.Loop

function Act.Playing
   return sPlaying is true
end Act.Playing

function Act.Looping
   return sLooping is true
end Act.Looping

function Act.Now
   return max(0, actNum(sNow, 0))
end Act.Now

command Act.Seek pT
   put max(0, min(Act.Length(), pT)) into sNow
   put empty into sPreview
end Act.Seek

-- show the first figure in this pose until the scene goes on (for the pose sliders)
command Act.Preview pAngles
   put pAngles into sPreview
end Act.Preview

-- on by pDT seconds, start the powers (fx) that are due, and draw
command Act.Frame pDT
   local tOld, tI
   if sGroup is empty then exit Act.Frame
   if sPlaying is true and pDT > 0 then
      put sNow into tOld
      add pDT to sNow
      repeat for each line tI in sCues
         if sCue[tI]["does"] is "fx" and sCue[tI]["t0"] > tOld and sCue[tI]["t0"] <= sNow then actFire tI
      end repeat
      if sNow >= Act.Length() then
         if sLooping is true then
            put -0.001 into sNow
         else
            put Act.Length() into sNow
            put false into sPlaying
         end if
      end if
   end if
   Act.Draw Act.Now()
end Act.Frame

-- a place for a power: a figure's name, "middle" (between the first two) or an x
private function actPlace pWord
   local tA, tB
   if pWord is a number then return pWord
   if pWord is among the lines of sActors then
      put Act.At(pWord, Act.Now()) into tA
      return tA["x"]
   end if
   put Act.At(line 1 of sActors, Act.Now()) into tA
   put Act.At(line 2 of sActors, Act.Now()) into tB
   return (tA["x"] + tB["x"]) / 2
end actPlace

-- fx: power=..., at=who|middle|x, up=px over the floor, to=, toup= ; shape=heart; size=
private command actFire pCue
   local tSet, tX, tY, tX2, tY2, i, tA, tHX, tHY
   put sCue[pCue]["set"] into tSet
   if not Power.Exists(tSet["power"]) then exit actFire
   put sLeft + actPlace(tSet["at"]) into tX
   put sFloorY - actNum(tSet["up"], 60) into tY
   if tSet["shape"] is "heart" then
      repeat with i = 1 to 14
         put 360 * (i - 0.5) / 14 * kDeg into tA
         put actNum(tSet["size"], 5) into tHX
         put round(tY - tHX * (13 * cos(tA) - 5 * cos(2 * tA) - 2 * cos(3 * tA) - cos(4 * tA))) into tHY
         put round(tX + tHX * 16 * sin(tA) ^ 3) into tHX
         get Emit.Fire(tSet["power"], tHX & comma & tHY, tHX & comma & (tHY - 100), "dummy")
      end repeat
      exit actFire
   end if
   put tX into tX2
   if tSet["to"] is not empty then put sLeft + actPlace(tSet["to"]) into tX2
   put sFloorY - actNum(tSet["toup"], actNum(tSet["up"], 60)) into tY2
   get Emit.Fire(tSet["power"], round(tX) & comma & round(tY), round(tX2) & comma & round(tY2), "dummy")
end actFire

private command actMakeLine pName, pColor, pSize, pFilled
   if there is a graphic pName then exit actMakeLine
   reset the templateGraphic
   set the style of the templateGraphic to "polygon"
   set the foregroundColor of the templateGraphic to pColor
   set the backgroundColor of the templateGraphic to pColor
   set the filled of the templateGraphic to pFilled
   set the lineSize of the templateGraphic to pSize
   set the capStyle of the templateGraphic to "round"
   set the joinStyle of the templateGraphic to "round"
   set the antialiased of the templateGraphic to true
   create graphic pName in group sGroup
   put pName & cr after sMade
end actMakeLine

private command actMakeWords pName, pColor, pSize, pWide
   if there is a field pName then exit actMakeWords
   reset the templateField
   set the foregroundColor of the templateField to pColor
   set the textColor of the templateField to pColor
   set the backgroundColor of the templateField to "6,8,14"
   set the opaque of the templateField to false
   set the showBorder of the templateField to false
   set the threeD of the templateField to false
   set the lockText of the templateField to true
   set the traversalOn of the templateField to false
   set the textAlign of the templateField to "center"
   set the textSize of the templateField to pSize
   create field pName in group sGroup
   set the width of it to pWide
   set the height of it to pSize * 2
   put pName & cr after sMade
end actMakeWords

private command actWords pName, pText, pX, pY
   if pText is empty then
      set the visible of field pName to false
   else
      if the text of field pName is not pText then set the text of field pName to pText
      set the loc of field pName to round(pX) & comma & round(pY)
      set the visible of field pName to true
   end if
end actWords

-- the whole picture at a time
command Act.Draw pT
   local tWho, tState, tFig, tName, tX, tPts, tHalf, tC, tThing, tI, tFirst, tHeadY
   lock screen
   put true into tFirst
   put sW / 2 into tHalf
   repeat for each line tWho in sActors
      if tWho is empty then next repeat
      put "Act_Fig_" & tWho into tName
      actMakeLine tName, Act.Color(tWho), 3, false
      actMakeWords "Act_Name_" & tWho, Act.Color(tWho), 11, 80
      actMakeWords "Act_Say_" & tWho, "240,240,245", 15, 240
      put Act.At(tWho, pT) into tState
      if tFirst and sPreview is not empty then put sPreview into tState["angles"]
      put false into tFirst
      set the visible of graphic tName to tState["here"]
      if tState["here"] is not true then
         actWords "Act_Name_" & tWho, empty, 0, 0
         actWords "Act_Say_" & tWho, empty, 0, 0
         next repeat
      end if
      put Act.Figure(tState, sLeft, sFloorY) into tFig
      set the points of graphic tName to tFig["pts"]
      put sLeft + tState["x"] into tX
      actWords "Act_Name_" & tWho, tWho, tX, sFloorY + 16
      -- two who stand close speak at two heights
      put sFloorY - kFigH - tState["lift"] - 26 into tHeadY
      if tWho is line 2 of sActors then subtract 20 from tHeadY
      actWords "Act_Say_" & tWho, Act.Saying(tWho, pT), max(sLeft + 112, min(sLeft + sW - 112, tX)), tHeadY
   end repeat
   repeat for each line tWho in sThings
      if tWho is empty then next repeat
      put "Act_Thing_" & tWho into tName
      actMakeLine tName, Act.Color(tWho), 1, true
      put Act.Thing(tWho, pT) into tThing
      put sLeft + tThing["x"] into tX
      put sFloorY + tThing["y"] into tC
      put empty into tPts
      repeat for each item tI in "-4_-8,4_-8,4_8,-4_8,-4_-8"
         replace "_" with comma in tI
         put actTurnPoint((tX + item 1 of tI) & comma & (tC + item 2 of tI), tX, tC, tThing["turn"]) & cr after tPts
      end repeat
      delete the last char of tPts
      set the points of graphic tName to tPts
      set the visible of graphic tName to tThing["here"]
   end repeat
   actMakeWords "Act_Title", "255,208,64", 26, 600
   actWords "Act_Title", Act.Saying("stage", pT), sLeft + tHalf, sFloorY - 270
   unlock screen
end Act.Draw
