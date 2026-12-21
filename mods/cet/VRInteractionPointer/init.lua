-- VRInteractionPointer 0.3.1.5 RB-lock candidate, based on verified Stage C reading assist.
-- World aim and visual placement are independent. No simulated button presses.
local mode,side=1,1
local eyeTracking,showGazeReticle=false,false
local anchorScanner,retentionDegrees=true,18
local readState={}
local anchorState={}
local manualEnabled,manualTarget,manualNativeReported=false,nil,false
local readSerial,anchorSent=0,0
local anchorError=nil
local displayRay,visualMode=nil,nil
local hiddenGraphics={}
local gazeRay,gazeAge,gazeReported=nil,0,nil
local function resetGaze() gazeRay,gazeAge,displayRay=nil,0,nil end
local lastError,active=nil,false
local vision,carrying,takedown
local widget,baseline,root,window,nextFind=nil,nil,nil,nil,0
local visualError,visualEnabled=nil,true
local gain,gainY,biasX,biasY=6.0,1.0,0,0
local travelRange,wristOnly=1.5,true
local companions={}
local companionError=nil
local aimHeld,lastAimPoint=false,nil
local function log(msg)
  print(msg)
  pcall(function() if spdlog and spdlog.info then spdlog.info(msg) end end)
end
local function sendAnchor(token,direction)
  if token==0 and anchorSent==0 then return end
  if type(VRScannerHudAnchorAt)~='function' then return end
  local ok,result=pcall(VRScannerHudAnchorAt,token,direction or Vector4.new(0,0,0,0))
  if ok and result==true then anchorSent=token
  elseif not anchorError then
    anchorError=tostring(result); log('[VRScannerReading] native anchor unavailable: '..anchorError)
  end
end
local function resetReading()
  readState={}; anchorState={}; sendAnchor(0)
end
-- Manual lock is separate from automatic reading retention.
local function clearManual(reason)
  if manualTarget then
    log('[VRScannerLock] released '..manualTarget.id..' ('..reason..')')
    manualTarget=nil
    resetReading()
    displayRay=nil
  end
end
local function pollManual(eligible)
  if type(VRScannerLockPoll)~='function' then
    if eligible and not manualNativeReported then
      log('[VRScannerLock] native unavailable; install matching RB-lock DLL')
      manualNativeReported=true
    end
    clearManual('native unavailable')
    return false
  end
  manualNativeReported=false
  local ok,code=pcall(VRScannerLockPoll,eligible)
  code=ok and tonumber(code) or -1
  if not eligible or not code or code<0 then
    clearManual('scanner input unavailable')
    return false
  end
  return code==1
end
local function nextReadSerial()
  readSerial=readSerial%2147483646+1; return readSerial
end
-- Keep the verified scanner tolerances while enabled. Restore original flats on disable/shutdown.
local angularTestMode = nil
local angularSaved = {}
local angularFields = {
  {key='scanning.activator.lookAtObjectToleranceYaw', minimum=60},
  {key='scanning.activator.lookAtObjectTolerancePitch', minimum=60},
  {key='AimAssist.AimAssistCommon_Scanning.firstPassAngleRange', minimum=90, euler=true}
}
local function angularLog(msg)
  log('[VRScannerTweaks] '..msg)
end
local function readAngular(field)
  local v=TweakDB:GetFlat(field.key)
  if field.euler then
    if v==nil then error('missing flat '..field.key) end
    local r,p,y=tonumber(v.roll),tonumber(v.pitch),tonumber(v.yaw)
    if not r or not p or not y then error('invalid EulerAngles '..field.key) end
    return {r,p,y}
  end
  if type(v)~='number' then error('missing or non-numeric flat '..field.key) end
  return v
end
local function sameAngular(a,b)
  if type(a)=='table' and type(b)=='table' then
    return sameAngular(a[1],b[1]) and sameAngular(a[2],b[2]) and sameAngular(a[3],b[3])
  end
  return type(a)=='number' and type(b)=='number' and math.abs(a-b)<0.001
end
local function angularText(v)
  if type(v)=='table' then return string.format('(%g,%g,%g)',v[1],v[2],v[3]) end
  return tostring(v)
end
local function writeAngular(field,value)
  local encoded=value
  if field.euler then encoded=EulerAngles.new(value[1],value[2],value[3]) end
  local result=TweakDB:SetFlat(field.key,encoded)
  local actual=readAngular(field)
  if result==false or not sameAngular(actual,value) then
    error('write/read-back failed '..field.key..' actual='..angularText(actual)..' result='..tostring(result))
  end
  return actual
end
local function restoreAngular()
  local restored=true
  for i=#angularSaved,1,-1 do
    local s=angularSaved[i]
    local ok,err=pcall(function()
      local now=readAngular(s.field)
      if sameAngular(now,s.original) then return end
      if not sameAngular(now,s.applied) then
        angularLog('restore skipped (changed externally): '..s.field.key..' current='..angularText(now))
        return
      end
      writeAngular(s.field,s.original)
      angularLog('restored '..s.field.key..'='..angularText(s.original))
    end)
    if ok then table.remove(angularSaved,i)
    else restored=false; angularLog('RESTORE ERROR '..tostring(err)) end
  end
  return restored
end
local function setAngularMode(requested)
  if requested==angularTestMode then return end
  angularTestMode=requested -- no repeated writes or retries every frame
  angularLog('requested mode='..tostring(requested))
  if not restoreAngular() then angularLog('aborted: restoration failed; restart game'); return end
  if requested==0 then angularLog('mode=0 (original values)'); return end
  local ok,err=pcall(function()
    -- Read all requested fields before changing any of them.
    local pending={}
    for _,f in ipairs(angularFields) do
        local old=readAngular(f)
        local new
        if f.euler then new={old[1],math.max(old[2],f.minimum),math.max(old[3],f.minimum)}
        else new=math.max(old,f.minimum) end
        pending[#pending+1]={field=f,original=old,applied=new}
    end
    for _,s in ipairs(pending) do
      angularLog('original '..s.field.key..'='..angularText(s.original))
      if not sameAngular(s.original,s.applied) then
        angularSaved[#angularSaved+1]=s
        writeAngular(s.field,s.applied)
      end
      angularLog('verified '..s.field.key..'='..angularText(readAngular(s.field)))
    end
  end)
  if not ok then
    angularLog('APPLY ERROR '..tostring(err)); restoreAngular()
  else angularLog('scanner tolerances applied') end
end
-- Some CET/game startup orders expose natives later than the script is loaded.
-- Fail closed and retry on later ticks; never skip the lobby or menu guards.
local nativeReported=nil
local nativeAvailable=false
local function nativeReady()
  for _,binding in ipairs({
      {'VRLobbyActive',VRLobbyActive},{'VRStereoPreGame',VRStereoPreGame},
      {'VRStereoOverlayOpen',VRStereoOverlayOpen},{'VRInteractionMenuOpen',VRInteractionMenuOpen},
      {'VRHandHolds',VRHandHolds},{'VRMenuPointer',VRMenuPointer},{'VRReachAim',VRReachAim},
      {'VRScannerAim',VRScannerAim},{'VRInteractionGaze',VRInteractionGaze},
      {'VRScannerHudAnchorAt',VRScannerHudAnchorAt}}) do
    local name=binding[1]
    if type(binding[2])~='function' then
      if nativeReported~=name then log('[VRInteractionPointer] waiting for native '..name); nativeReported=name end
      return false
    end
  end
  if nativeReported~=false then log('[VRInteractionPointer] scanner native bridge ready'); nativeReported=false end
  return true
end
local settings
local nextSettings=0
local function syncSettings()
  if not settings then
    settings=NewObject('VRInteractionPointerSettings')
    if not settings then error('Settings class unavailable') end
    ModSettings.RegisterListenerToClass(settings)
  end
  local previousMode,previousSide=mode,side
  mode=settings.mode; side=settings.side; visualEnabled=settings.visualEnabled
  local manual=settings.manualLock==true
  if manual~=manualEnabled or mode~=previousMode or side~=previousSide then clearManual('settings changed') end
  manualEnabled=manual
  local wanted=settings.eyeTracking==true
  local anchor=settings.anchorScanner==true
  local degrees=math.max(0,math.min(35,tonumber(settings.retentionDegrees) or 18))
  local visible=settings.showGazeReticle==true
  if eyeTracking~=wanted then clearManual('aim mode changed'); resetGaze(); resetReading() end
  if anchorScanner~=anchor or retentionDegrees~=degrees or showGazeReticle~=visible then resetReading() end
  eyeTracking=wanted; showGazeReticle=visible
  anchorScanner,retentionDegrees=anchor,degrees
  gain=settings.gain; gainY=settings.gainY; biasX=settings.biasX; biasY=settings.biasY
  travelRange=settings.travelRange; wristOnly=settings.wristOnly
  -- Never apply scanner tweaks against an incomplete/stock native bridge.
  nativeAvailable = nativeReady()
  setAngularMode(mode~=0 and nativeAvailable and 3 or 0)
end
local function vec(x,y) local v=Vector2.new(); v.X=x; v.Y=y; return v end
local function restoreCompanions()
  for _,c in ipairs(companions) do
    if c.applied then
      pcall(function()
        local t=c.w:GetTranslation()
        -- Only undo our offset if it is still present. A native animation may have reset it.
        if math.abs(t.X-c.lastX)<0.05 and math.abs(t.Y-c.lastY)<0.05 then
          c.w:SetTranslation(vec(c.baseX,c.baseY)); c.w:FlagForVisualInvalidation()
        end
      end)
      c.applied=false
    end
  end
end
local function restoreGraphics()
  for _,g in ipairs(hiddenGraphics) do
    if g.suppressed then
      pcall(function()
        if not g.w:IsVisible() then g.w:SetVisible(true); g.w:FlagForVisualInvalidation() end
      end)
    end
  end
  hiddenGraphics={}
end
local function restore()
  restoreGraphics(); displayRay,visualMode=nil,nil
  restoreCompanions(); companions={}
  if widget and baseline then pcall(function() widget:SetTranslation(baseline); widget:FlagForVisualInvalidation() end) end
  widget,baseline,root,window=nil,nil,nil,nil
end
local function child(w,n)
  local c=w and w:GetWidgetByPathName(CName.new(n))
  if c and NameToString(c:GetName())==n then return c end
end
local function find(w,depth)
  if not w or depth>12 then return nil end
  if NameToString(w:GetName())=='crosshair' and child(w,'crossDot') then return w end
  if w:IsA(CName.new('inkCompoundWidget')) then
    for i=0,w:GetNumChildren()-1 do local r=find(w:GetWidgetByIndex(i),depth+1); if r then return r end end
  end
end
-- Exact sibling paths verified against the live scanner HUD inventory.
local function nameOf(w) return NameToString(w:GetName()) end
local function findCompanions()
  companions={}
  local overlay=widget:GetParentWidget()
  if not overlay or nameOf(overlay)~='scanner_overlay' then
    log('[VRScannerHUD] unexpected crosshair parent; leaving sibling widgets unchanged')
    return
  end
  -- The first two retain the previous behavior. The last two are the visible
  -- zoom and distance arrow/number pairs. Translate the containers, not their
  -- children, so the native layout, text, margins and animations stay intact.
  local expected={'ProgressBarMain','zoomArrowsHolder','zoomMover','distanceHolder'}
  for _,n in ipairs(expected) do
    local w=child(overlay,n)
    if w then
      companions[#companions+1]={w=w,path='scanner_overlay/'..n,applied=false}
    else
      log('[VRScannerHUD] missing sibling: '..n)
    end
  end
end
local function parentScale(w)
  local sx,sy=1,1
  local a=w:GetParentWidget()
  for i=1,32 do
    if not a then break end
    local v=a:GetScale(); sx=sx*v.X; sy=sy*v.Y
    a=a:GetParentWidget()
  end
  if math.abs(sx)<0.0001 or math.abs(sy)<0.0001 then return 1,1 end
  return sx,sy
end
local function moveCompanions(dx,dy)
  local rsx,rsy=parentScale(widget)
  for _,c in ipairs(companions) do
    local ok,err=pcall(function()
      local t=c.w:GetTranslation()
      -- A different native transform is a new animation baseline, not our previous offset.
      if not c.applied or math.abs(t.X-c.lastX)>0.05 or math.abs(t.Y-c.lastY)>0.05 then
        c.baseX,c.baseY=t.X,t.Y
      end
      local sx,sy=parentScale(c.w)
      c.lastX,c.lastY=c.baseX+dx*rsx/sx,c.baseY+dy*rsy/sy
      c.w:SetTranslation(vec(c.lastX,c.lastY)); c.applied=true
      c.w:FlagForVisualInvalidation()
    end)
    if not ok and companionError~=tostring(err) then companionError=tostring(err); log('[VRInteractionPointer] indicator: '..companionError) end
  end
end
local function safeMoveCompanions(dx,dy)
  local ok,err=pcall(moveCompanions,dx,dy)
  if not ok and companionError~=tostring(err) then companionError=tostring(err); log('[VRInteractionPointer] indicators: '..companionError) end
end
local function locate()
  local layer=Game.VRInkLayer(CName.new('inkHUDLayer'))
  if not layer then return end
  local controllers=layer:GetGameControllers()
  for _,c in ipairs(controllers) do
    local class=NameToString(c:GetClassName())
    if class=='gameuiScannerGameController' or class=='scannerGameController' then
      local r=c:GetRootWidget(); local w=find(r,0)
      if w then widget=w; root=r; window=r:GetParentWidget(); local t=w:GetTranslation(); baseline=vec(t.X,t.Y); local ok,err=pcall(findCompanions); if not ok then log('[VRInteractionPointer] indicator discovery: '..tostring(err)) end; return end
    end
  end
end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function visual(point, ray, force)
  if not visualEnabled and not force then return end
  if not widget then
    if os.time()<nextFind then return end
    nextFind=os.time()+1; locate(); if not widget then return end
  end
  local cam=Game.GetCameraSystem()
  local f,r=cam:GetActiveCameraForward(),cam:GetActiveCameraRight()
  local u={x=r.y*f.z-r.z*f.y,y=r.z*f.x-r.x*f.z,z=r.x*f.y-r.y*f.x}
  local d=ray
  if not wristOnly then
    local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
    d={x=point.x-t.position.x,y=point.y-t.position.y,z=point.z-t.position.z}
  end
  local depth=dot(d,f); local fov=cam:GetActiveCameraFOV()
  if depth<=0.05 or not fov or fov<=1 or fov>=179 then
    widget:SetTranslation(baseline); safeMoveCompanions(0,0); return
  end
  local width,height=3840,2160
  local baseK=height*0.5/math.tan(math.rad(fov)*0.5)
  local k=baseK*gain
  local hx,hy=dot(d,r)/depth,dot(d,u)/depth
  -- Absolute angular mapping: equal angular changes have equal HUD displacement.
  -- This is the earlier visual mapping only. Stable mode returns the independent world point below.
  hx,hy=math.atan(hx),math.atan(hy)
  local x=hx*k+biasX; local y=-hy*k*gainY+biasY
  local function clamp(v,m) return math.max(-m,math.min(m,v)) end
  local range=math.max(1,math.min(4,tonumber(travelRange) or 1.5))
  local cx,cy=clamp(x,width*0.48*range),clamp(y,height*0.48*range)
  widget:SetTranslation(vec(baseline.X+cx,baseline.Y+cy))
  local actual=widget:GetTranslation()
  safeMoveCompanions(actual.X-baseline.X,actual.Y-baseline.Y)
  widget:FlagForVisualInvalidation(); root:FlagForVisualInvalidation(); if window then window:FlagForVisualInvalidation() end
  -- Visual offsets never feed back into targeting.
  return point
end

-- Real OpenXR VIEW-space gaze -> game world direction. No target smoothing.
-- Brief tracking loss holds the last direction; longer loss relinquishes the native aim.
local function unit(v)
  local n=math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z)
  if not (n>0.001 and n<100) then return nil end
  return {x=v.x/n,y=v.y/n,z=v.z/n}
end
local function eyeRay(dt)
  local step=math.max(0,math.min(0.1,tonumber(dt) or 0))
  local g=type(VRInteractionGaze)=='function' and VRInteractionGaze() or nil
  if not g or g.w<0.5 then
    gazeAge=gazeAge+step
    if gazeReported~=false then log('[VRInteractionEye] gaze unavailable; check OpenXR eye tracking/bindings'); gazeReported=false end
    if gazeAge<=0.15 and gazeRay then return gazeRay end
    resetGaze(); return nil
  end
  if gazeReported~=true then log('[VRInteractionEye] real OpenXR gaze active'); gazeReported=true end
  local cam=Game.GetCameraSystem()
  local f,r=cam:GetActiveCameraForward(),cam:GetActiveCameraRight()
  local u={x=r.y*f.z-r.z*f.y,y=r.z*f.x-r.x*f.z,z=r.x*f.y-r.y*f.x}
  local raw={x=r.x*g.x+u.x*g.y-f.x*g.z,y=r.y*g.x+u.y*g.y-f.y*g.z,z=r.z*g.x+u.z*g.y-f.z*g.z}
  raw=unit(raw); if not raw then resetGaze(); return nil end
  gazeRay=raw
  gazeAge=0
  return gazeRay
end
-- Reading assist: retain the last real, accepted world-space aim after a
-- short stable selection. No fabricated entity IDs or target blackboard writes.
-- Leave the cone for 120 ms to release; don't re-lock the same ID until the
-- game reports a new selection (or none). This deliberately permits close-target
-- switching by reducing the angle or closing/reopening the scanner.
local function selectedScanner()
  local defs=GetAllBlackboardDefs().UI_Scanner
  local board=Game.GetBlackboardSystem():Get(defs)
  if not board or not board:GetBool(defs.UIVisible) then return nil end
  local id=board:GetEntityID(defs.ScannedObject)
  if not id then return nil end
  local h=tostring(id.hash)
  if h=='0ULL' or h=='0' or h=='nil' then return nil end
  return h,id
end
local function xyz(v) return {x=v.x,y=v.y,z=v.z} end
local function distanceSq(a,b)
  local x,y,z=a.x-b.x,a.y-b.y,a.z-b.z; return x*x+y*y+z*z
end
local function readingStep(point,ray,dt)
  if retentionDegrees<=0 and not anchorScanner then readState={}; return point,0,false end
  local ok,id=pcall(selectedScanner)
  if not ok or not id then
    -- Keep the last free sample: the game's selected ID may arrive a frame later.
    local last=readState.lastFree
    readState={}; readState.lastFree=last
    return point,0,false
  end
  local origin={x=point.x-15*ray.x,y=point.y-15*ray.y,z=point.z-15*ray.z}
  local step=math.max(0,math.min(0.1,tonumber(dt) or 0))
  local r=readState
  if id~=r.id then
    local last=r.lastFree
    r={id=id,age=0,outside=0,lastFree=last,candidate=last or {point=xyz(point),origin=origin}}
    readState=r
  end
  if r.blocked then return point,0,false end
  if not r.token then
    if gazeAge>0 then return point,0,false end
    r.age=r.age+step
    if r.age<0.10 then return point,0,false end
    r.token=nextReadSerial()
  end
  if distanceSq(origin,r.candidate.origin)>1.0 then
    r.blocked=true; return point,0,false
  end
  local token=(anchorScanner and not showGazeReticle) and r.token or 0
  if retentionDegrees<=0 then return point,token,false end
  local p=r.candidate.point
  local toward=unit({x=p.x-origin.x,y=p.y-origin.y,z=p.z-origin.z})
  if not toward then r.blocked=true; return point,0,false end
  local inside=dot(ray,toward)>=math.cos(math.rad(retentionDegrees))
  if gazeAge<=0 then r.outside=inside and 0 or (r.outside+step) end
  -- Never acquire a lock if the eye is already outside the acquisition cone.
  if (not r.held and not inside) or r.outside>=0.12 then
    r.blocked=true
    log('[VRScannerReading] released '..id)
    return point,0,false
  end
  if not r.held then log('[VRScannerReading] retained '..id); r.held=true end
  return Vector4.new(p.x,p.y,p.z,1),token,true
end
-- Read the selected entity's authored scanner slot, not the look-at hit.
-- All engine calls are isolated; unavailable slots/entities retain the prior ray anchor.
local function anchorTry(fn)
  local ok,p=pcall(fn)
  if ok then return p end
end
local function anchorXYZ(p)
  if not p then return nil end
  return anchorTry(function()
    local x,y,z=tonumber(p.x),tonumber(p.y),tonumber(p.z)
    if not x or not y or not z or not (math.abs(x)<1e6 and math.abs(y)<1e6 and math.abs(z)<1e6) then return nil end
    return {x=x,y=y,z=z}
  end)
end
local function anchorWorldPosition(t)
  -- CET returns native out parameters after the return value; WorldPosition
  -- is fixed point (17 fractional bits). Prefer the game conversion when exposed.
  local p=anchorTry(function() return t.Position end) or anchorTry(function() return t.position end)
  if not p then return nil end
  local v=anchorTry(function() return WorldPosition.ToVector4(p) end)
  return anchorXYZ(v) or anchorTry(function()
    return anchorXYZ({x=tonumber(p.x.Bits)/131072,y=tonumber(p.y.Bits)/131072,z=tonumber(p.z.Bits)/131072})
  end)
end
local function scannerSlotPosition(component,name)
  if not component then return nil end
  local ok,t=component:GetSlotTransform(CName.new(name))
  if ok~=true or not t then return nil end
  return anchorWorldPosition(t)
end
local function scannerEntityAnchor(id,origin,acquisition)
  local selected,entityId=selectedScanner()
  if selected~=id or not entityId then return nil,'selection unavailable' end
  local ent=Game.FindEntityByID(entityId)
  if not ent or (type(IsDefined)=='function' and not IsDefined(ent)) then return nil,'entity unavailable' end
  local function valid(p)
    if not p then return nil end
    local d=unit({x=p.x-origin.x,y=p.y-origin.y,z=p.z-origin.z})
    if not d or distanceSq(p,origin)<0.0025 or (p.x==0 and p.y==0 and p.z==0) then return nil end
    -- Reject an implausible, distant or wildly off-ray reference point. This
    -- guards large composite entities or invalid slot/pivot data, not selection.
    if acquisition then
      local a=unit({x=acquisition.x-origin.x,y=acquisition.y-origin.y,z=acquisition.z-origin.z})
      if a and dot(a,d)<0.25 then return nil end
    end
    return p
  end
  local root=anchorXYZ(anchorTry(function() return ent:GetWorldPosition() end))
  local slot=valid(anchorTry(function()
    return scannerSlotPosition(ent:FindComponentByName(CName.new('UI_Slots')),'UI_Interaction')
  end))
  if slot then return slot,'UI_Interaction',root end
  -- A puppet's origin is generally near its feet. Use its authored chest
  -- hit-representation slot when the normal scanner slot is absent.
  local chest=valid(anchorTry(function()
    return scannerSlotPosition(ent:GetHitRepresantationSlotComponent(),'Chest')
  end))
  if chest then return chest,'Chest',root end
  if valid(root) then return root,'entity origin',root end
  return nil,'no valid entity point',root
end
-- An RB press acquires the actual game-reported selection. Follow the
-- acquired entity reference by its live root translation; never write a fake
-- target ID or retain an arbitrary gaze ray after the entity is invalid.
local function cameraOrigin()
  local cam=Game.GetCameraSystem()
  local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
  return anchorXYZ(t.position)
end
local function manualDirection(origin,point)
  if not origin or not point then return nil end
  return unit({x=point.x-origin.x,y=point.y-origin.y,z=point.z-origin.z})
end
local function manualAcquire(origin,acquisition)
  local ok,id,entityId=pcall(selectedScanner)
  if not ok or not id or not entityId or not origin then
    log('[VRScannerLock] no valid selected object')
    return nil
  end
  if eyeTracking and gazeAge>0 then
    log('[VRScannerLock] acquisition skipped: stale gaze')
    return nil
  end
  local prior=(readState.id==id and readState.candidate and readState.candidate.point) or acquisition
  local good,point,why,root=pcall(scannerEntityAnchor,id,origin,prior)
  if not good or not point or not root or not manualDirection(origin,point) then
    log('[VRScannerLock] cannot resolve selected object')
    return nil
  end
  manualTarget={id=id,entityId=entityId,
    offset={x=point.x-root.x,y=point.y-root.y,z=point.z-root.z},
    point=point,anchorPoint=xyz(point),anchorToken=nextReadSerial(),missing=0}
  resetReading(); displayRay=nil
  log('[VRScannerLock] locked '..id..' ('..tostring(why)..')')
  return Vector4.new(point.x,point.y,point.z,1)
end
local function manualContinue(origin,dt)
  local m=manualTarget
  if not m then return nil end
  local ent=anchorTry(function() return Game.FindEntityByID(m.entityId) end)
  local root=ent and anchorXYZ(anchorTry(function()
    if type(IsDefined)=='function' and not IsDefined(ent) then return nil end
    return ent:GetWorldPosition()
  end))
  if not root or not origin then clearManual('object unavailable'); return nil end
  local p={x=root.x+m.offset.x,y=root.y+m.offset.y,z=root.z+m.offset.z}
  if not manualDirection(origin,p) then clearManual('object out of aim range'); return nil end
  -- Brief engine selection transitions are tolerated, but the game must
  -- keep confirming the same target; don't aim an invalid target indefinitely.
  local ok,selected=pcall(selectedScanner)
  local step=math.max(0,math.min(0.1,tonumber(dt) or 0))
  m.missing=(ok and selected==m.id) and 0 or (m.missing+step)
  if m.missing>=0.35 then clearManual('selection lost'); return nil end
  m.point=p
  return Vector4.new(p.x,p.y,p.z,1)
end
local function manualPlacement()
  local m=manualTarget
  if not m or not eyeTracking or not anchorScanner or showGazeReticle then return 0 end
  -- Keep the old reading plane stable for small animation movement; follow
  -- substantial root translation using a new native anchor acquisition token.
  if distanceSq(m.point,m.anchorPoint)>=0.25*0.25 then
    m.anchorPoint=xyz(m.point)
    m.anchorToken=nextReadSerial()
  end
  anchorState={point=m.anchorPoint,hasEntityAnchor=true,token=m.anchorToken}
  return m.anchorToken
end
-- Placement lifetime follows the actual selected entity, NOT the retention cone.
-- A brief missing blackboard sample does not move an already-held panel.
local function placementStep(origin,dt)
  if not anchorScanner or showGazeReticle then anchorState={}; return 0 end
  local id=readState.id
  local step=math.max(0,math.min(0.1,tonumber(dt) or 0))
  local a=anchorState
  if not id then
    a.missing=(a.missing or 0)+step
    if a.missing>=0.15 then anchorState={}; return 0 end
    return a.token or 0
  end
  if id~=a.id then
    a={id=id,age=0,origin=origin,point=readState.candidate and readState.candidate.point}; anchorState=a
  end
  a.missing=0
  if a.blocked then return 0 end
  if distanceSq(origin,a.origin)>1.0 then a.blocked=true; return 0 end
  if not a.token then
    if gazeAge>0 then return 0 end
    a.age=a.age+step
    if a.age<0.10 then return 0 end
    -- Snapshot once, at acquisition. Looking at the panel later cannot
    -- reposition it. Do not write this position into readState or VRScannerAim.
    local ok,p=pcall(scannerEntityAnchor,id,origin,a.point)
    if ok and p then a.point=p; a.hasEntityAnchor=true end
    a.token=nextReadSerial()
  end
  return a.token
end
-- Project the fixed entity reference point (or acquisition fallback) into OpenXR VIEW coordinates.
-- Do not use the current eye direction: the player may already be reading.
-- Send entity distance for the near-proxy parallax correction. False restores
-- the original fixed near plane. Never used for aim or retention.
local anchorParallaxCorrection=true
local function placementDirection(origin)
  local p=anchorState.point
  if not p or not origin then return nil end
  local d=unit({x=p.x-origin.x,y=p.y-origin.y,z=p.z-origin.z})
  if not d then return nil end
  local cam=Game.GetCameraSystem()
  local f,r=cam:GetActiveCameraForward(),cam:GetActiveCameraRight()
  local u={x=r.y*f.z-r.z*f.y,y=r.z*f.x-r.x*f.z,z=r.x*f.y-r.y*f.x}
  local g=unit({x=dot(d,r),y=dot(d,u),z=-dot(d,f)})
  if not g then return nil end
  local w=1
  if anchorParallaxCorrection and anchorState.hasEntityAnchor then
    local distance=math.sqrt(distanceSq(p,origin))
    if distance>0.05 and distance<10000 then w=1+distance end
  end
  return Vector4.new(g.x,g.y,g.z,w)
end
-- Optional visual-only smoothing; never used for the published targeting point.
local function gazeVisual(point, ray, dt)
  if showGazeReticle then
    local step=math.max(0,math.min(0.1,tonumber(dt) or 0))
    if displayRay then
      local a=1-math.exp(-step/0.1)
      displayRay=unit({x=displayRay.x+(ray.x-displayRay.x)*a,
                       y=displayRay.y+(ray.y-displayRay.y)*a,
                       z=displayRay.z+(ray.z-displayRay.z)*a}) or ray
    else displayRay=ray end
    -- visual() can use point rather than ray if wristOnly is off; give it a
    -- separate visual point too. The actual point is never reassigned.
    local cam=Game.GetCameraSystem()
    local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
    local p=Vector4.new(t.position.x+15*displayRay.x,t.position.y+15*displayRay.y,t.position.z+15*displayRay.z,1)
    visual(p,displayRay,true)
    return
  end
  if not widget then
    if os.time()<nextFind then return end
    nextFind=os.time()+1; locate(); if not widget then return end
  end
  if #hiddenGraphics==0 then
    -- Keep the native loading bar and busy indicator inside crosshair, and all
    -- sibling information panels. Only suppress the verified aiming graphics.
    for _,n in ipairs({'crossDot','crossLine','crossCircle','outerCircle','innercircle'}) do
      local w=child(widget,n)
      if w then hiddenGraphics[#hiddenGraphics+1]={w=w,suppressed=false} end
    end
  end
  for _,g in ipairs(hiddenGraphics) do
    if g.w:IsVisible() then
      g.w:SetVisible(false); g.suppressed=true; g.w:FlagForVisualInvalidation()
    end
  end
end
local nativeScannerHeld = false
local function clearNativeScanner()
  if nativeScannerHeld then
    pcall(VRScannerAim,Vector4.new(0,0,0,0))
    nativeScannerHeld=false
  end
end
local function tick(dt)
  if mode == 0 or not nativeAvailable then return false end
  local p = Game.GetPlayer()
  if not p or Game.GetSystemRequestsHandler():IsGamePaused() or Game.GetMountedVehicle(p) ~= nil then return false end
  if VRLobbyActive() or VRStereoPreGame() or VRStereoOverlayOpen() then return false end
  if VRInteractionMenuOpen() then return false end
  if VRHandHolds(side) then return false end
  if not vision then
    local d = GetAllBlackboardDefs().PlayerStateMachine
    vision, carrying, takedown = d.Vision, d.Carrying, d.Takedown
  end
  local bb = p:GetPlayerStateMachineBlackboard()
  if not bb or bb:GetBool(carrying) or bb:GetInt(takedown) ~= 0 then return false end
  local scanning=bb:GetInt(vision) ~= 0
  if mode == 1 and not scanning then return false end
  local pressed=pollManual(scanning and manualEnabled)
  if pressed and manualTarget then clearManual('RB'); pressed=false end
  local lockedOrigin
  local lockedPoint
  if manualTarget then
    lockedOrigin=cameraOrigin()
    lockedPoint=manualContinue(lockedOrigin,dt)
  end
  local x,y,z,n,point
  local anchorToken,retained=0,false
  local rawPoint,rawOrigin
  if lockedPoint then
    local ray=manualDirection(lockedOrigin,lockedPoint)
    if not ray then clearManual('invalid aim'); return false end
    point=lockedPoint; x,y,z,n=ray.x,ray.y,ray.z,1
  elseif eyeTracking then
    local ray=eyeRay(dt)
    if not ray then return false end
    x,y,z,n=ray.x,ray.y,ray.z,1
    local cam=Game.GetCameraSystem()
    local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
    point=Vector4.new(t.position.x+15*x,t.position.y+15*y,t.position.z+15*z,1)
  else
  local pos = p:GetWorldPosition()
  local h = VRMenuPointer(Vector4.new(pos.x,pos.y,pos.z,1),Vector4.new(1,0,0,0),Vector4.new(0,0,1,0),Vector4.new(1,1,0,0))
  if not h or #h < 8 then return false end
  local o,e = h[side*4+3],h[side*4+4]
  x,y,z = e.x-o.x,e.y-o.y,e.z-o.z
  n = math.sqrt(x*x+y*y+z*z)
  if not (n > 0.001 and n < 10000) then return false end
  -- Aim toward a distant point on the controller ray. This approximates pointing
  -- from the game's eye origin; it is not a controller-origin physics raycast.
  local d = 15/n
  point = Vector4.new(o.x+x*d,o.y+y*d,o.z+z*d,1)
  end
  if scanning then
    if wristOnly and not manualTarget then
      -- Use the hand's world direction from the eye origin. Head rotation never
      -- enters the aim calculation; only eye translation changes this point.
      local cam=Game.GetCameraSystem()
      local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
      point=Vector4.new(t.position.x+15*x/n,t.position.y+15*y/n,t.position.z+15*z/n,1)
    end
    if pressed and not manualTarget then
      lockedOrigin=cameraOrigin()
      lockedPoint=manualAcquire(lockedOrigin,xyz(point))
      if lockedPoint then
        local ray=manualDirection(lockedOrigin,lockedPoint)
        if not ray then clearManual('invalid acquisition'); return false end
        point=lockedPoint; x,y,z,n=ray.x,ray.y,ray.z,1
      end
    end
    local wanted=eyeTracking and (showGazeReticle and 'gaze-display' or 'gaze-hidden') or 'controller'
    if visualMode and visualMode~=wanted then restore(); nextFind=0 end
    visualMode=wanted
    if manualTarget then
      -- The displayed ray follows the locked target. Missing HUD widgets
      -- must not cancel the independent native aim.
      local fn=eyeTracking and gazeVisual or visual
      local ok,err
      if eyeTracking then ok,err=pcall(fn,point,{x=x/n,y=y/n,z=z/n},dt)
      else ok,err=pcall(fn,point,{x=x/n,y=y/n,z=z/n}) end
      if not ok then
        if visualError~=tostring(err) then log('[VRScannerLock] visual: '..tostring(err)); visualError=tostring(err) end
        restore(); nextFind=os.time()+2
      end
    elseif eyeTracking then
      local ok,err=pcall(gazeVisual,point,{x=x/n,y=y/n,z=z/n},dt)
      if not ok then
        if visualError~=tostring(err) then log('[VRInteractionPointer] gaze visual: '..tostring(err)); visualError=tostring(err) end
        restore(); nextFind=os.time()+2
      end
      -- A missing widget or failed HUD operation must never block gaze aim.
      rawPoint=xyz(point)
      rawOrigin={x=point.x-15*x/n,y=point.y-15*y/n,z=point.z-15*z/n}
      local good,aim,token,held=pcall(readingStep,point,{x=x/n,y=y/n,z=z/n},dt)
      if good then point,anchorToken,retained=aim,token,held
      else
        resetReading()
        if lastError~=tostring(aim) then lastError=tostring(aim); log('[VRScannerReading] '..lastError) end
      end
    else
      local ok,err=pcall(visual,point,{x=x/n,y=y/n,z=z/n})
      if not ok then
        if visualError~=tostring(err) then log('[VRInteractionPointer] reticle: '..tostring(err)); visualError=tostring(err) end
        restore(); nextFind=os.time()+2
      elseif visualEnabled then
        if not err then return false end
        point=err
      end
      if visualEnabled and not ok then return false end
    end
  else clearManual('scanner closed'); restore(); resetReading() end
  -- Existing ordinary-interaction prototype is retained in mode 2, unchanged.
  local useLegacy = not scanning
  if useLegacy then
    if type(VRReachHold) == "function" then VRReachHold(point,0.25) end
    VRReachAim(point)
    aimHeld=true; lastAimPoint=point
  elseif aimHeld then
    if lastAimPoint and type(VRReachHold)=='function' then pcall(VRReachHold,lastAimPoint,0.0) end
    if type(VRReachAim)=='function' then pcall(VRReachAim,Vector4.new(0,0,0,0)) end
    aimHeld=false; lastAimPoint=nil
  end
  if scanning then
    if type(VRScannerAim)~="function" then error("Scanner native missing: install the tested LookAt DLL") end
    local accepted=VRScannerAim(point)==true
    if not accepted then
      clearNativeScanner()
      return false
    end
    nativeScannerHeld=true
    if manualTarget then
      local token=manualPlacement()
      local direction=nil
      if token~=0 then
        local ok,result=pcall(placementDirection,lockedOrigin)
        if ok then direction=result end
      end
      sendAnchor(token,direction)
    elseif eyeTracking then
      if not retained and rawPoint and gazeAge==0 then readState.lastFree={point=rawPoint,origin=rawOrigin} end
      local token=rawOrigin and placementStep(rawOrigin,dt) or 0
      local direction=nil
      if token~=0 then
        local ok,result=pcall(placementDirection,rawOrigin)
        if ok then direction=result end
      end
      sendAnchor(token,direction)
    else resetReading() end
  else clearNativeScanner() end
  return true
end
local function releaseReach()
  if aimHeld then
    if lastAimPoint and type(VRReachHold)=='function' then pcall(VRReachHold,lastAimPoint,0.0) end
    if type(VRReachAim)=='function' then pcall(VRReachAim,Vector4.new(0,0,0,0)) end
    aimHeld=false; lastAimPoint=nil
  end
end
registerForEvent('onUpdate',function(dt)
  if os.time()>=nextSettings then
    nextSettings=os.time()+1
    local ok,err=pcall(syncSettings)
    if not ok then
      if lastError~=tostring(err) then lastError=tostring(err); log('[VRInteractionPointer] settings: '..lastError) end
      mode=0
    end
    if not visualEnabled and widget and not eyeTracking then restore() end
  end
  local ok,result=pcall(tick,dt)
  if not ok then
    if lastError~=tostring(result) then lastError=tostring(result); log('[VRInteractionPointer] '..lastError) end
    mode=0
  end
  active=ok and result==true
  if not active then
    pollManual(false); clearManual('scanner inactive'); resetGaze(); resetReading(); clearNativeScanner(); releaseReach()
    if widget then restore() end
  end
end)
registerForEvent('onInit',function()
  log('[VRInteractionPointer] 0.3.1.5 RB-lock candidate; separate automatic retention, upstream menus')
end)
registerForEvent('onShutdown',function()
  pollManual(false); clearManual('shutdown'); resetReading(); restoreAngular(); clearNativeScanner(); releaseReach(); restore()
  if settings then pcall(function() ModSettings.UnregisterListenerToClass(settings) end) end
end)
return { status=function() return {mode=mode,side=side,active=active,error=lastError,manualLocked=manualTarget~=nil,manualTarget=manualTarget and manualTarget.id or nil} end }
