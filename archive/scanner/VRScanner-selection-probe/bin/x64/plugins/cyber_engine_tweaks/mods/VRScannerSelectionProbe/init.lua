-- VRScannerSelectionProbe: read-only diagnostics, no targeting or HUD writes.
local elapsed, scanning, samples = 0, false, 0
local tag = '[VRScannerSelectionProbe] '
local function log(message)
  local line = os.date('%Y-%m-%d %H:%M:%S ') .. tag .. message
  local ok = pcall(function()
    local f = assert(io.open('scanner-selection.log', 'a'))
    f:write(line .. '\n'); f:close()
  end)
  -- Also log through CET if the standalone file is unavailable.
  if not ok then pcall(function() print(line) end) end
end
local function read(fn)
  local ok, v = pcall(fn)
  if not ok then return 'ERR:' .. tostring(v):gsub('[\r\n]+',' ') end
  if v == nil then return 'nil' end
  return tostring(v)
end
local function id(v)
  if v == nil then return 'none' end
  return tostring(v.hash)
end
local function objid(o)
  if not o or not IsDefined(o) then return 'none' end
  return id(o:GetEntityID())
end
local function vec(v)
  return string.format('%.4f,%.4f,%.4f',v.x,v.y,v.z)
end
local function sample()
  local p=Game.GetPlayer()
  if not p or not IsDefined(p) or Game.GetSystemRequestsHandler():IsGamePaused() then return end
  local defs=GetAllBlackboardDefs()
  local bs=Game.GetBlackboardSystem()
  local s=bs:Get(defs.UI_Scanner)
  local visible=s and s:GetBool(defs.UI_Scanner.UIVisible)
  if not visible then
    if scanning then scanning=false; log('scanner closed') end
    return
  end
  if not scanning then scanning=true; log('scanner opened') end
  samples=samples+1
  local fields={
    'sample='..samples,
    'scanned='..read(function() return id(s:GetEntityID(defs.UI_Scanner.ScannedObject)) end),
    'progress='..read(function() return s:GetFloat(defs.UI_Scanner.CurrentProgress) end),
    'scannerLookAt='..read(function() return s:GetBool(defs.UI_Scanner.ScannerLookAt) end),
    'distance='..read(function() return s:GetFloat(defs.UI_Scanner.scannerObjectDistance) end),
    'crosshair='..read(function() return id(bs:Get(defs.UI_TargetingInfo):GetEntityID(defs.UI_TargetingInfo.CrosshairRaycastTarget)) end),
    'visible='..read(function() return id(bs:Get(defs.UI_TargetingInfo):GetEntityID(defs.UI_TargetingInfo.CurrentVisibleTarget)) end),
    'obstructed='..read(function() return id(bs:Get(defs.UI_TargetingInfo):GetEntityID(defs.UI_TargetingInfo.CurrentObstructedTarget)) end),
    'lookAt='..read(function() return objid(Game.GetTargetingSystem():GetLookAtObject(p,false,false)) end),
    'head='..read(function() return vec(Game.GetCameraSystem():GetActiveCameraForward()) end)
  }
  log(table.concat(fields,' | '))
end
local lastError
registerForEvent('onInit',function() log('startup v1; read-only scanner blackboard probe') end)
registerForEvent('onUpdate',function(dt)
  elapsed=elapsed+(tonumber(dt) or 0)
  if elapsed<0.25 then return end
  elapsed=0
  local ok,err=pcall(sample)
  if not ok and tostring(err)~=lastError then lastError=tostring(err); log('sample error: '..lastError) end
end)
registerForEvent('onShutdown',function() log('shutdown samples='..samples) end)
