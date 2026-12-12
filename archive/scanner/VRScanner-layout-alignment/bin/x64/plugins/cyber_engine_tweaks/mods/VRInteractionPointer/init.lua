-- v0.10: absolute angular projection, stable aim publication. No simulated button presses.
local mode = 1 -- 0 off, 1 scanner only, 2 on-foot interaction
local side = 1 -- right hand
local lastError = nil
local active = false
local vision, carrying, takedown
-- Preserve v0.8 reticle inverse projection.
local widget, baseline, root, window, nextFind = nil,nil,nil,nil,0
local visualError, visualEnabled = nil,true
local gain, biasX, biasY = 6.0,0,0
local moveScanIndicators, travelRange, refreshScanAim = true, 1.5, true
local companions, treeLogged = {}, false
local companionError = nil
local directionOnly = false
local angularProjection = true
local wristOnly = true
local legacyReach = true
local scannerPose = false
local fixedScannerTest = false
local worldStableAim = true -- scanner-only; world ray drives HUD, not vice versa
local aimHeld = false
local lastAimPoint = nil
local diagnostics = true
local nextDiag = 0
local nextHeartbeat = 0
local useOriginalScale = false
local gainY = 1.0
local reticleTargeting, projectionCalibration = true, 9.0
local function log(msg)
  print(msg)
  pcall(function() if spdlog and spdlog.info then spdlog.info(msg) end end)
  local ok, f = pcall(io.open, 'pointer-diagnostics.log', 'a')
  if ok and f then f:write(os.date('%Y-%m-%d %H:%M:%S ')..msg..'\n'); f:close() end
end
-- Scanner-only TweakDB experiment. No changes to the on-disk database.
local angularTestMode = nil
local angularSaved = {}
local angularFields = {
  {key='scanning.activator.lookAtObjectToleranceYaw', group=1, minimum=60},
  {key='scanning.activator.lookAtObjectTolerancePitch', group=1, minimum=60},
  {key='AimAssist.AimAssistCommon_Scanning.firstPassAngleRange', group=2, minimum=90, euler=true}
}
local function angularLog(msg)
  log('[VRScannerTweaks] '..msg)
  local ok,f=pcall(io.open,'scanner-angular-test.log','a')
  if ok and f then f:write(os.date('%Y-%m-%d %H:%M:%S ')..msg..'\n'); f:close() end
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
  if requested~=1 and requested~=2 and requested~=3 then angularLog('invalid mode'); return end
  local ok,err=pcall(function()
    -- Read all requested fields before changing any of them.
    local pending={}
    for _,f in ipairs(angularFields) do
      if requested==3 or requested==f.group then
        local old=readAngular(f)
        local new
        if f.euler then new={old[1],math.max(old[2],f.minimum),math.max(old[3],f.minimum)}
        else new=math.max(old,f.minimum) end
        pending[#pending+1]={field=f,original=old,applied=new}
      end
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
  else angularLog('mode='..requested..' applied; reopen scanner to test') end
end
local settings
local nextSettings=0
local function syncSettings()
  if not settings then
    settings=NewObject('VRInteractionPointerSettings')
    if not settings then error('Settings class unavailable') end
    ModSettings.RegisterListenerToClass(settings)
  end
  reticleTargeting=settings.reticleTargeting; projectionCalibration=settings.projectionCalibration
  mode=settings.mode; side=settings.side; visualEnabled=settings.visualEnabled
  gain=settings.gain; gainY=settings.gainY; biasX=settings.biasX; biasY=settings.biasY
  directionOnly=settings.directionOnly; useOriginalScale=settings.useOriginalScale; diagnostics=settings.diagnostics
  moveScanIndicators=settings.moveScanIndicators; travelRange=settings.travelRange; refreshScanAim=settings.refreshScanAim
  angularProjection=settings.angularProjection; wristOnly=settings.wristOnly
  legacyReach=settings.legacyReach
  scannerPose=settings.scannerPose == true
  fixedScannerTest=settings.fixedScannerTest == true
  worldStableAim=settings.worldStableAim == true
  setAngularMode(mode~=0 and settings.angularTestMode or 0)
end
local function vec(x,y) local v=Vector2.new(); v.X=x; v.Y=y; return v end
-- Stable aim HUD: use layout coordinates, not independent render translations.
-- The scanner circle is scaled by native animations; the arrow containers are not.
-- Keep the original widget paths and animation targets intact.
local stableMargins={}
local stableMarginFailed=false
local function getMargin(w)
  local m=w:GetMargin()
  return {left=m.left,top=m.top,right=m.right,bottom=m.bottom}
end
local function marginEqual(a,b)
  return a and b and math.abs(a.left-b.left)<0.05 and math.abs(a.top-b.top)<0.05
    and math.abs(a.right-b.right)<0.05 and math.abs(a.bottom-b.bottom)<0.05
end
local function setMargin(w,m)
  w:SetMargin(inkMargin.new({left=m.left,top=m.top,right=m.right,bottom=m.bottom}))
  w:FlagForVisualInvalidation()
end
local function restoreStableMargins(onlyCompanions)
  for key,c in pairs(stableMargins) do
    if not onlyCompanions or key~='crosshair' then
      pcall(function()
        if marginEqual(getMargin(c.w),c.last) then setMargin(c.w,c.base) end
      end)
      stableMargins[key]=nil
    end
  end
end
local function shiftStableMargin(key,w,dx,dy)
  local m=getMargin(w)
  local c=stableMargins[key]
  if not c then c={w=w,base=m}; stableMargins[key]=c
  elseif not marginEqual(m,c.last) then
    -- Respect native changes rather than accumulating our own offsets.
    c.base=m
  end
  local b=c.base
  c.last={left=b.left+dx,top=b.top+dy,right=b.right,bottom=b.bottom}
  setMargin(w,c.last)
end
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
local function restore()
  restoreStableMargins(); stableMarginFailed=false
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
  local paths={}
  for _,c in ipairs(companions) do paths[#paths+1]=c.path end
  log('[VRScannerHUD] exact companions ('..#companions..'): '..table.concat(paths,', '))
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
  if not moveScanIndicators then restoreCompanions(); return end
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
      if diagnostics and not c.reported and (math.abs(dx)>1 or math.abs(dy)>1) then
        local actual=c.w:GetTranslation()
        log(string.format('[VRScannerHUD] %s base=(%.2f,%.2f) requested=(%.2f,%.2f) readback=(%.2f,%.2f)',
          c.path,c.baseX,c.baseY,c.lastX,c.lastY,actual.X,actual.Y))
        c.reported=true
      end
    end)
    if not ok and companionError~=tostring(err) then companionError=tostring(err); log('[VRInteractionPointer] indicator: '..companionError) end
  end
end
local function safeMoveCompanions(dx,dy)
  local ok,err=pcall(moveCompanions,dx,dy)
  if not ok and companionError~=tostring(err) then companionError=tostring(err); log('[VRInteractionPointer] indicators: '..companionError) end
end
local function moveStableHud(dx,dy)
  if stableMarginFailed then return false end
  local ok,err=pcall(function()
    -- Never leave a previous render-translation displacement on these widgets.
    restoreCompanions()
    widget:SetTranslation(baseline)
    shiftStableMargin('crosshair',widget,dx,dy)
    if moveScanIndicators then
      for _,c in ipairs(companions) do
        shiftStableMargin(c.path,c.w,dx,dy)
      end
    else
      restoreStableMargins(true)
    end
    widget:FlagForVisualInvalidation()
  end)
  if not ok then
    restoreStableMargins()
    stableMarginFailed=true
    log('[VRScannerHUD] layout-margin alignment unavailable; using prior translations: '..tostring(err))
  end
  return ok
end
local function dumpOtherScannerControllers(controllers)
  if not diagnostics then return end
  local lines={}
  local function walk(w,path,depth)
    if not w or depth>16 or #lines>=1000 then return end
    local n=nameOf(w); local p=path..'/'..n
    lines[#lines+1]=p
    if w:IsA(CName.new('inkCompoundWidget')) then
      for i=0,w:GetNumChildren()-1 do walk(w:GetWidgetByIndex(i),p,depth+1) end
    end
  end
  for _,c in ipairs(controllers) do
    local class=NameToString(c:GetClassName())
    if class:lower():find('scann',1,true) then
      pcall(walk,c:GetRootWidget(),class,0)
    end
  end
  local ok,f=pcall(io.open,'pointer-all-scanner-widgets.txt','w')
  if ok and f then f:write(table.concat(lines,'\n')..'\n'); f:close() end
  pcall(function() if spdlog and spdlog.info then for _,line in ipairs(lines) do spdlog.info('[VRInteractionPointer scanner tree] '..line) end end end)
end
local dumpedAll=false
local function locate()
  local layer=Game.VRInkLayer(CName.new('inkHUDLayer'))
  if not layer then return end
  local controllers=layer:GetGameControllers()
  if diagnostics and not dumpedAll then dumpedAll=true; pcall(dumpOtherScannerControllers,controllers) end
  for _,c in ipairs(controllers) do
    local class=NameToString(c:GetClassName())
    if class=='gameuiScannerGameController' or class=='scannerGameController' then
      local r=c:GetRootWidget(); local w=find(r,0)
      if w then widget=w; root=r; window=r:GetParentWidget(); local t=w:GetTranslation(); baseline=vec(t.X,t.Y); log('[VRInteractionPointer] native scanner reticle found'); local ok,err=pcall(findCompanions); if not ok then log('[VRInteractionPointer] indicator discovery: '..tostring(err)) end; return end
    end
  end
end
local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
local function visual(point, ray)
  if not visualEnabled then return end
  if not widget then
    if os.time()<nextFind then return end
    nextFind=os.time()+1; locate(); if not widget then return end
  end
  local cam=Game.GetCameraSystem()
  local f,r=cam:GetActiveCameraForward(),cam:GetActiveCameraRight()
  local u={x=r.y*f.z-r.z*f.y,y=r.z*f.x-r.x*f.z,z=r.x*f.y-r.y*f.x}
  local d=ray
  if worldStableAim or not (directionOnly or wristOnly) then
    local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
    d={x=point.x-t.position.x,y=point.y-t.position.y,z=point.z-t.position.z}
  end
  local depth=dot(d,f); local fov=cam:GetActiveCameraFOV()
  if depth<=0.05 or not fov or fov<=1 or fov>=179 then
    if diagnostics and os.time()>=nextDiag then nextDiag=os.time()+1; log('[VRInteractionPointer] projection rejected: depth='..tostring(depth)..' fov='..tostring(fov)) end
    restoreStableMargins(); widget:SetTranslation(baseline); safeMoveCompanions(0,0); return
  end
  local size=widget:GetParentWidget():GetSize()
  local width,height=size.X,size.Y
  if height<100 then height=2160 end
  if width<100 then width=3840 end
  if not useOriginalScale then width,height=3840,2160 end
  local baseK=height*0.5/math.tan(math.rad(fov)*0.5)
  local k=baseK*(worldStableAim and projectionCalibration or gain)
  local hx,hy=dot(d,r)/depth,dot(d,u)/depth
  -- Absolute angular mapping: equal angular changes have equal HUD displacement.
  -- Stable mode projects the submitted world point with perspective math.
  -- The previous angular/inverse projection remains available for comparison.
  if angularProjection and not worldStableAim then hx,hy=math.atan(hx),math.atan(hy) end
  local x=hx*k+biasX; local y=-hy*k*gainY+biasY
  local function clamp(v,m) return math.max(-m,math.min(m,v)) end
  local range=math.max(1,math.min(4,tonumber(travelRange) or 1.5))
  -- Stable targeting must not pin the reticle to a visible edge while the
  -- world ray continues beyond it. Allow offscreen travel, bounding only
  -- extreme coordinates for numerical safety.
  local limit=worldStableAim and 4.0 or 0.48*range
  local cx,cy=clamp(x,width*limit),clamp(y,height*limit)
  local marginAligned=false
  if worldStableAim then
    marginAligned=moveStableHud(cx,cy)
  else
    restoreStableMargins()
  end
  if not marginAligned then
    widget:SetTranslation(vec(baseline.X+cx,baseline.Y+cy))
    local actual=widget:GetTranslation()
    safeMoveCompanions(actual.X-baseline.X,actual.Y-baseline.Y)
  end
  widget:FlagForVisualInvalidation(); root:FlagForVisualInvalidation(); if window then window:FlagForVisualInvalidation() end
  if diagnostics and os.time()>=nextDiag then
    nextDiag=os.time()+1
    local actual=widget:GetTranslation()
    log(string.format('[VRScannerWorldAim] stable=%s clipped=%s point=(%.5f,%.5f,%.5f) calibration=%.2f', tostring(worldStableAim), tostring(x~=cx or y~=cy),point.x,point.y,point.z,projectionCalibration))
    if worldStableAim then
      local m=widget:GetMargin()
      log(string.format('[VRScannerHUD] layoutMargin=%s requestedOffset=(%.2f,%.2f) circleMargin=(%.2f,%.2f) renderTranslation=(%.2f,%.2f)',tostring(marginAligned),cx,cy,m.left,m.top,actual.X,actual.Y))
    end
    log(string.format('[VRInteractionPointer] projection=%s fov=%.2f depth=%.3f size=%.0fx%.0f offset=(%.1f,%.1f) actual=(%.1f,%.1f) ray=(%.3f,%.3f,%.3f)',tostring(directionOnly),fov,depth,width,height,x,y,actual.X,actual.Y,ray.x,ray.y,ray.z))
  end
  if worldStableAim then
    -- Never reconstruct or steer the world ray from widget position or clamp.
    return point
  end
  if reticleTargeting then
    local actual=widget:GetTranslation()
    local sx=(actual.X-baseline.X)/(baseK*projectionCalibration)
    local sy=-(actual.Y-baseline.Y)/(baseK*projectionCalibration)
    local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
    local dx,dy,dz=f.x+r.x*sx+u.x*sy,f.y+r.y*sx+u.y*sy,f.z+r.z*sx+u.z*sy
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len>0.001 then
      return Vector4.new(t.position.x+15*dx/len,t.position.y+15*dy/len,t.position.z+15*dz/len,1)
    end
  end
end

-- Diagnostic-only instrumentation: does not alter the targeting algorithm.
local nativeStats = {calls=0, accepted=0, rejected=0, errors=0, missing=0}
local nextNativeReport = 0
local function nativeReport(reason)
  local msg=string.format('[VRScannerDiag] %s reach=%s hold=%s scanner=%s active=%s calls=%d accepted=%d rejected=%d errors=%d missing=%d last=%s',
    reason.." legacy="..tostring(legacyReach).." pose="..tostring(scannerPose).." poseNative="..type(VRScannerAimPose),type(VRReachAim),type(VRReachHold),type(VRScannerAim),tostring(active),
    nativeStats.calls,nativeStats.accepted,nativeStats.rejected,nativeStats.errors,nativeStats.missing,tostring(nativeStats.last))
  log(msg)
  -- CET's per-mod logger remains available if direct file output is restricted.
  local ok,f,err=pcall(io.open,'scanner-native-diagnostics.log','a')
  if ok and f then f:write(os.date('%Y-%m-%d %H:%M:%S ')..msg..'\n'); f:close()
  elseif not nativeStats.fileWarning then
    nativeStats.fileWarning=true
    log('[VRScannerDiag] dedicated log unavailable: '..tostring(err or f))
  end
end
local nativeScannerHeld = false
local function clearNativeScanner()
  if nativeScannerHeld then
    pcall(VRScannerAim,Vector4.new(0,0,0,0))
    nativeScannerHeld=false
  end
end
-- Read-only measurements. Never modify targeting inputs, blackboards, or settings.
local measureCount, measureRef, measureRefHash, measureError = 0,nil,nil,nil
local function measureLog(message)
  local line=os.date('%Y-%m-%d %H:%M:%S ')..'[VRScannerMeasure] '..message
  local ok=pcall(function()
    local f=assert(io.open('scanner-fixed-ray.log','a'))
    f:write(line..'\n'); f:close()
  end)
  if not ok then pcall(log,line) end
end
local function measureVec(v)
  return string.format('%.5f,%.5f,%.5f',v.x,v.y,v.z)
end
local function measureUnit(x,y,z)
  local len=math.sqrt(x*x+y*y+z*z)
  if len<0.0001 then return nil end
  return {x=x/len,y=y/len,z=z/len}
end
local function measureDelta(a,b)
  return measureUnit(a.x-b.x,a.y-b.y,a.z-b.z)
end
local function measureAngle(a,b)
  if not a or not b then return 'NA' end
  return string.format('%.3f',math.deg(math.acos(math.max(-1,math.min(1,dot(a,b))))))
end
local function measureYaw(a,b)
  if not a or not b then return 'NA' end
  local aa,bb=measureUnit(a.x,a.y,0),measureUnit(b.x,b.y,0)
  return measureAngle(aa,bb)
end
-- Freeze the exact submitted world point after a stable scanner selection.
-- The diagnostic does not fabricate a selected entity or write scanner blackboards.
local lockPoint, lockHash, lockCandidate, lockElapsed, lockConfig = nil,nil,nil,0,nil
local function clearFixedRay(reason)
  if lockPoint then measureLog('LOCK RELEASE reason='..reason..' entity='..tostring(lockHash)) end
  lockPoint,lockHash,lockCandidate,lockElapsed,lockConfig=nil,nil,nil,0,nil
end
local function fixedRay(point, dt)
  if not fixedScannerTest then clearFixedRay('disabled'); return point end
  local defs=GetAllBlackboardDefs().UI_Scanner
  local board=Game.GetBlackboardSystem():Get(defs)
  if not board or not board:GetBool(defs.UIVisible) then
    clearFixedRay('scanner hidden'); return point
  end
  local config=tostring(scannerPose)..':'..tostring(legacyReach)..':'..tostring(angularTestMode)
  if lockConfig~=config then clearFixedRay('configuration changed'); lockConfig=config end
  if lockPoint then return Vector4.new(lockPoint.x,lockPoint.y,lockPoint.z,1) end
  local id=board:GetEntityID(defs.ScannedObject)
  local hash=tostring(id.hash)
  if hash=='0ULL' or hash=='0' or hash=='nil' then
    lockCandidate,lockElapsed=nil,0
    return point
  end
  if hash~=lockCandidate then lockCandidate,lockElapsed=hash,0 end
  lockElapsed=lockElapsed+math.max(0,math.min(0.1,tonumber(dt) or 1/45))
  if lockElapsed>=1.5 then
    lockPoint={x=point.x,y=point.y,z=point.z}; lockHash=hash
    measureRef,measureRefHash=id,hash
    measureLog('LOCK ACQUIRED entity='..hash..' point='..measureVec(lockPoint)..' pose='..tostring(scannerPose)..' angular='..tostring(angularTestMode))
    return Vector4.new(lockPoint.x,lockPoint.y,lockPoint.z,1)
  end
  return point
end
local function measureSample(point, livePoint)
  measureCount=measureCount+1
  if measureCount%10~=1 then return end
  local defs=GetAllBlackboardDefs().UI_Scanner
  local board=Game.GetBlackboardSystem():Get(defs)
  if not board or not board:GetBool(defs.UIVisible) then return end
  local id=board:GetEntityID(defs.ScannedObject)
  local hash=tostring(id.hash)
  if not measureRef and hash~='0ULL' and hash~='0' and hash~='nil' then
    measureRef,measureRefHash=id,hash
    measureLog('reference='..hash)
  end
  local cam=Game.GetCameraSystem()
  local transform=Transform.new(); cam:GetActiveCameraWorldTransform(transform)
  local origin=transform.position
  local f=cam:GetActiveCameraForward()
  local head=measureUnit(f.x,f.y,f.z)
  local aim=measureDelta(point,origin)
  local refDir,refPosition=nil,'NA'
  if measureRef then
    local ok,entity=pcall(function() return Game.FindEntityByID(measureRef) end)
    if ok and entity and IsDefined(entity) then
      local pos=entity:GetWorldPosition()
      refPosition=measureVec(pos)
      refDir=measureDelta(pos,origin)
    end
  end
  measureLog('sample='..measureCount..' pose='..tostring(scannerPose)..' legacy='..tostring(legacyReach)..' angular='..tostring(angularTestMode)..' selected='..hash..' reference='..tostring(measureRefHash)..' referenceSelected='..tostring(measureRefHash~=nil and hash==measureRefHash)..' progress='..tostring(board:GetFloat(defs.CurrentProgress))..' distance='..tostring(board:GetFloat(defs.scannerObjectDistance))..' head='..measureVec(f)..' origin='..measureVec(origin)..' requestedPoint='..measureVec(point)..' livePoint='..measureVec(livePoint or point)..' worldStable='..tostring(worldStableAim)..' fixedTest='..tostring(fixedScannerTest)..' locked='..tostring(lockPoint~=nil)..' lockEntity='..tostring(lockHash)..' referencePosition='..refPosition..' headAimAngle='..measureAngle(head,aim)..' headAimYaw='..measureYaw(head,aim)..' headReferenceAngle='..measureAngle(head,refDir)..' headReferenceYaw='..measureYaw(head,refDir)..' aimReferenceAngle='..measureAngle(aim,refDir))
end
local function measureEnd()
  if measureCount>0 then measureLog('end samples attempted='..measureCount) end
  measureCount,measureRef,measureRefHash=0,nil,nil
  clearFixedRay('scanner ended')
end

local function tick(dt)
  if mode == 0 then return false end
  local p = Game.GetPlayer()
  if not p or Game.GetSystemRequestsHandler():IsGamePaused() or Game.GetMountedVehicle(p) ~= nil then return false end
  if VRLobbyActive() or VRStereoPreGame() or VRStereoOverlayOpen() then return false end
  if VRHandHolds(side) then return false end
  if not vision then
    local d = GetAllBlackboardDefs().PlayerStateMachine
    vision, carrying, takedown = d.Vision, d.Carrying, d.Takedown
  end
  local bb = p:GetPlayerStateMachineBlackboard()
  if not bb or bb:GetBool(carrying) or bb:GetInt(takedown) ~= 0 then return false end
  if mode == 1 and bb:GetInt(vision) == 0 then return false end
  local pos = p:GetWorldPosition()
  local h = VRMenuPointer(Vector4.new(pos.x,pos.y,pos.z,1),Vector4.new(1,0,0,0),Vector4.new(0,0,1,0),Vector4.new(1,1,0,0))
  if not h or #h < 8 then return false end
  local o,e = h[side*4+3],h[side*4+4]
  local x,y,z = e.x-o.x,e.y-o.y,e.z-o.z
  local n = math.sqrt(x*x+y*y+z*z)
  if not (n > 0.001 and n < 10000) then return false end
  -- Aim toward a distant point on the controller ray. This approximates pointing
  -- from the game's eye origin; it is not a controller-origin physics raycast.
  local d = 15/n
  local point = Vector4.new(o.x+x*d,o.y+y*d,o.z+z*d,1)
  if bb:GetInt(vision) ~= 0 then
    if worldStableAim and (directionOnly or wristOnly) then
      -- Use the hand's world direction from the eye origin. Head rotation never
      -- enters the aim calculation; only eye translation changes this point.
      local cam=Game.GetCameraSystem()
      local t=Transform.new(); cam:GetActiveCameraWorldTransform(t)
      point=Vector4.new(t.position.x+15*x/n,t.position.y+15*y/n,t.position.z+15*z/n,1)
    end
    local ok,err=pcall(visual,point,{x=x/n,y=y/n,z=z/n})
    if not ok then
      if visualError~=tostring(err) then log('[VRInteractionPointer] reticle: '..tostring(err)); visualError=tostring(err) end
      restore(); nextFind=os.time()+2
    elseif (worldStableAim or reticleTargeting) and visualEnabled then
      if not err then return false end
      point=err
    end
    if (worldStableAim or reticleTargeting) and visualEnabled and not ok then return false end
  else restore() end
  local livePoint=point
  if bb:GetInt(vision) ~= 0 then
    point=fixedRay(point,dt)
  else
    clearFixedRay('vision inactive')
  end
  -- VRReachHold reserves the reach mechanic; VRReachAim publishes the point to
  -- the native ray hook (which consumes it later and expires it after 150 ms).
  -- Renew every CET update. A slightly longer hold tolerates mechanics tick gaps.
  local useLegacy = legacyReach or bb:GetInt(vision) == 0
  if useLegacy then
    if type(VRReachHold) == "function" then VRReachHold(point,0.25) end
    if refreshScanAim or type(VRReachHold) ~= "function" then VRReachAim(point) end
    aimHeld=true; lastAimPoint=point
  elseif aimHeld then
    if lastAimPoint and type(VRReachHold)=='function' then pcall(VRReachHold,lastAimPoint,0.0) end
    if type(VRReachAim)=='function' then pcall(VRReachAim,Vector4.new(0,0,0,0)) end
    aimHeld=false; lastAimPoint=nil
  end
  if bb:GetInt(vision) ~= 0 then
    if type(VRScannerAim)=="function" then
      nativeStats.calls=nativeStats.calls+1
      local fn = VRScannerAim
      if scannerPose then
        if type(VRScannerAimPose) ~= "function" then error("Scanner pose native missing: install pose DLL") end
        fn = VRScannerAimPose
      end
      local ok,result=pcall(fn,point)
      nativeStats.last=tostring(result)
      if not ok then
        nativeStats.errors=nativeStats.errors+1
        error(result) -- retain existing tick error handling
      end
      nativeScannerHeld=result == true
      if nativeScannerHeld then nativeStats.accepted=nativeStats.accepted+1
        local measured,err=pcall(measureSample,point,livePoint)
        if not measured and tostring(err)~=measureError then
          measureError=tostring(err); pcall(measureLog,'measurement error: '..measureError)
        end
      else nativeStats.rejected=nativeStats.rejected+1 end
    else
      nativeStats.missing=nativeStats.missing+1
      clearNativeScanner()
    end
  else clearNativeScanner(); pcall(measureEnd) end
  return true
end
registerForEvent('onUpdate',function(dt)
  if os.time()>=nextSettings then
    nextSettings=os.time()+1
    local ok,err=pcall(syncSettings)
    if not ok and lastError~=tostring(err) then lastError=tostring(err); log("[VRInteractionPointer] settings: "..lastError) end
    if not visualEnabled and widget then restore() end
  end
  local ok,result = pcall(tick,dt)
  if not ok then
    if lastError ~= tostring(result) then log('[VRInteractionPointer] '..tostring(result)); lastError=tostring(result) end
    mode=0
  end
  active=ok and result==true
  if os.time()>=nextNativeReport then
    nextNativeReport=os.time()+5
    nativeReport("update")
  end
  if diagnostics and os.time()>=nextHeartbeat then
    nextHeartbeat=os.time()+5
    log('[VRInteractionPointer] heartbeat active='..tostring(active)..' widget='..tostring(widget~=nil)..' mode='..mode)
  end
  if not active then
    pcall(measureEnd)
    clearNativeScanner()
    if aimHeld then
      -- Release only once, so the normal reach mechanic regains control.
      if lastAimPoint and type(VRReachHold)=='function' then pcall(VRReachHold,lastAimPoint,0.0) end
      if type(VRReachAim)=='function' then pcall(VRReachAim,Vector4.new(0,0,0,0)) end
      aimHeld=false; lastAimPoint=nil
    end
    if widget then restore() end
  end
end)
registerForEvent('onInit',function()
  log('[VRInteractionPointer] world-stable scanner v3; exact scanner HUD siblings retained')
  nativeReport('startup')
  pcall(measureLog,'startup world-stable scanner v3')
end)
registerForEvent('onShutdown',function()
  nativeReport('shutdown')
  pcall(measureEnd)
  restoreAngular()
  clearNativeScanner()
  if aimHeld then
    if lastAimPoint and type(VRReachHold)=='function' then pcall(VRReachHold,lastAimPoint,0.0) end
    if type(VRReachAim)=='function' then pcall(VRReachAim,Vector4.new(0,0,0,0)) end
  end
  restore()
  if settings then pcall(function() ModSettings.UnregisterListenerToClass(settings) end) end
end)
return { status=function() return {mode=mode,side=side,active=active,error=lastError} end }
