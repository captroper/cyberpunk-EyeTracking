-- Read-only, independent diagnostic for the working world-stable scanner.
-- Never sets a widget property, changes settings, or publishes targeting input.
local filename='scanner-alignment.log'
local elapsed, wasOpen, sample, errors=0,false,0,0
local roots={}
local function safe(fn, fallback)
  local ok,v=pcall(fn); if ok and v~=nil then return v end; return fallback
end
local function name(v) return safe(function() return NameToString(v) end,'?') end
local function xy(v) return safe(function() return string.format('%.2f,%.2f',v.X,v.Y) end,'?') end
local function xyz(v) return safe(function() return string.format('%.5f,%.5f,%.5f',v.x,v.y,v.z) end,'?') end
local function margin(w) return safe(function() local m=w:GetMargin(); return string.format('%.2f,%.2f,%.2f,%.2f',m.left,m.top,m.right,m.bottom) end,'?') end
local function append(s,mode)
  local f=assert(io.open(filename,mode or 'a')); f:write(s,'\n'); f:close()
end
local function widgetName(w) return safe(function() return name(w:GetName()) end,'?') end
local function children(w)
  local out={}
  if safe(function() return w:IsA(CName.new('inkCompoundWidget')) end,false) then
    local n=safe(function() return w:GetNumChildren() end,0)
    for i=0,math.min(n-1,200) do
      local c=safe(function() return w:GetWidgetByIndex(i) end,nil)
      if c then out[#out+1]=c end
    end
  end
  return out
end
local function find(w,depth)
  if not w or depth>12 then return nil end
  if widgetName(w)=='scanner_overlay' then
    for _,c in ipairs(children(w)) do if widgetName(c)=='crosshair' then return w end end
  end
  for _,c in ipairs(children(w)) do local r=find(c,depth+1); if r then return r end end
end
local function locate()
  local layer=Game.VRInkLayer(CName.new('inkHUDLayer'))
  if not layer then return end
  roots={}
  for _,c in ipairs(layer:GetGameControllers() or {}) do
    local class=safe(function() return name(c:GetClassName()) end,'?')
    if class=='gameuiScannerGameController' or class=='scannerGameController' or class:lower():find('scannerborder',1,true) or class:lower():find('scannercrosshair',1,true) then
      local root=safe(function() return c:GetRootWidget() end,nil)
      if root then roots[#roots+1]={class=class,root=root,overlay=find(root,0)} end
    end
  end
end
local targets={crosshair=true,zoomMover=true,distanceHolder=true,ProgressBarMain=true,zoomArrowsHolder=true}
local function snapshot(board,defs)
  sample=sample+1
  if #roots==0 or sample%10==1 then locate() end
  local cam=Game.GetCameraSystem()
  local selected=safe(function() return tostring(board:GetEntityID(defs.ScannedObject).hash) end,'?')
  local out={string.format('\nSAMPLE %d %s selected=%s progress=%s head=%s right=%s',sample,os.date('%Y-%m-%d %H:%M:%S'),selected,tostring(safe(function() return board:GetFloat(defs.CurrentProgress) end,'?')),xyz(safe(function() return cam:GetActiveCameraForward() end,nil)),xyz(safe(function() return cam:GetActiveCameraRight() end,nil)))}
  local count=0
  local function record(w,path,deep,depth)
    if not w or count>=250 then return end
    count=count+1
    out[#out+1]=string.format('%s T=%s M=%s S=%s rot=%s anchor=%s size=%s vis=%s opacity=%s texture=%s',path,xy(safe(function() return w:GetTranslation() end,nil)),margin(w),xy(safe(function() return w:GetScale() end,nil)),tostring(safe(function() return w:GetRotation() end,'?')),tostring(safe(function() return w:GetAnchor() end,'?')),xy(safe(function() return w:GetSize() end,nil)),tostring(safe(function() return w:IsVisible() end,'?')),tostring(safe(function() return w:GetOpacity() end,'?')),safe(function() return name(w:GetTexturePart()) end,'-'))
    if deep and depth<7 then
      for i,c in ipairs(children(w)) do record(c,path..'/'..widgetName(c)..'['..i..']',true,depth+1) end
    end
  end
  for _,r in ipairs(roots) do
    if r.overlay then
      local p=r.overlay
      for i=1,7 do
        if not p then break end
        record(p,r.class..'/ancestor'..i..'/'..widgetName(p),false,0)
        p=safe(function() return p:GetParentWidget() end,nil)
      end
      for i,c in ipairs(children(r.overlay)) do
        local n=widgetName(c)
        record(c,r.class..'/scanner_overlay/'..n..'['..i..']',targets[n]==true,0)
      end
    else
      record(r.root,r.class..'/'..widgetName(r.root),true,0)
    end
  end
  out[#out+1]='END SAMPLE widgets='..count..' controllers='..#roots
  append(table.concat(out,'\n'))
end
registerForEvent('onInit',function() pcall(append,'VRScanner alignment probe v1; read-only; no targeting or widget writes','w') end)
registerForEvent('onUpdate',function(dt)
  local ok,err=pcall(function()
    local p=Game.GetPlayer(); if not p or Game.GetSystemRequestsHandler():IsGamePaused() then return end
    local bb=p:GetPlayerStateMachineBlackboard(); if not bb then return end
    local focus=bb:GetInt(GetAllBlackboardDefs().PlayerStateMachine.Vision)~=0
    if not focus then
      if wasOpen then append('SCANNER CLOSED'); roots={}; wasOpen=false end
      elapsed=0; return
    end
    local defs=GetAllBlackboardDefs().UI_Scanner
    local board=Game.GetBlackboardSystem():Get(defs)
    if not board then return end
    if not wasOpen then wasOpen=true; elapsed=0.25; roots={}; append('SCANNER OPEN') end
    elapsed=elapsed+math.max(0,math.min(0.1,tonumber(dt) or 0))
    if elapsed>=0.25 then elapsed=0; snapshot(board,defs) end
  end)
  if not ok and errors<5 then errors=errors+1; pcall(append,'ERROR '..tostring(err)) end
end)
