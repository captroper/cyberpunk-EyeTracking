-- Read-only live HUD inventory for VR scanner arrows; no targeting changes.
local elapsed, phase, seen, retries = 0, nil, {}, 0
local fileName = 'scanner-hud-inventory.txt'
local function safe(fn, fallback)
  local ok,v=pcall(fn); if ok and v~=nil then return v end; return fallback
end
local function cname(v) return safe(function() return NameToString(v) end,tostring(v)) end
local function xy(v) if not v then return '?' end; return safe(function() return string.format('%.2f,%.2f',v.X,v.Y) end,'?') end
local function write(text,mode)
  local f=assert(io.open(fileName,mode or 'a')); f:write(text,'\n'); f:close()
end
local function snapshot(label)
  local lines={string.format('\n=== %s %s ===',label,os.date('%Y-%m-%d %H:%M:%S'))}
  local visited=0
  local function walk(w,path,depth,parentVisible)
    if not w or depth>24 or visited>=12000 then return end
    visited=visited+1
    local name=safe(function() return cname(w:GetName()) end,'?')
    local class=safe(function() return cname(w:GetClassName()) end,'?')
    local visible=safe(function() return w:IsVisible() end,'?')
    local effective=parentVisible and visible~=false
    local opacity=safe(function() return w:GetOpacity() end,'?')
    local texture=safe(function() return cname(w:GetTexturePart()) end,'-')
    local size=xy(safe(function() return w:GetSize() end,nil))
    local translation=xy(safe(function() return w:GetTranslation() end,nil))
    local scale=xy(safe(function() return w:GetScale() end,nil))
    local margin=safe(function() local m=w:GetMargin(); return string.format('%.1f,%.1f,%.1f,%.1f',m.left,m.top,m.right,m.bottom) end,'?')
    local p=path..'/'..name
    lines[#lines+1]=string.format('%s | %s | visible=%s effective=%s opacity=%s texture=%s size=%s translation=%s scale=%s margin=%s',p,class,tostring(visible),tostring(effective),tostring(opacity),tostring(texture),size,translation,scale,margin)
    if safe(function() return w:IsA(CName.new('inkCompoundWidget')) end,false) then
      local count=safe(function() return w:GetNumChildren() end,0)
      for i=0,math.min(count-1,2000) do
        walk(safe(function() return w:GetWidgetByIndex(i) end,nil),p..'['..i..']',depth+1,effective)
        if visited>=12000 then break end
      end
    end
  end
  local defs=GetAllBlackboardDefs().UI_Scanner
  local board=Game.GetBlackboardSystem():Get(defs)
  lines[#lines+1]='selected='..safe(function() return tostring(board:GetEntityID(defs.ScannedObject).hash) end,'?')
  for _,layerName in ipairs({'inkHUDLayer','inkGameNotificationsLayer','inkSystemNotificationsLayer'}) do
    local layer=safe(function() return Game.VRInkLayer(CName.new(layerName)) end,nil)
    local controllers=layer and safe(function() return layer:GetGameControllers() end,nil)
    lines[#lines+1]='LAYER '..layerName..' controllers='..(controllers and tostring(#controllers) or 'unavailable')
    if controllers then
      for i,c in ipairs(controllers) do
        local class=safe(function() return cname(c:GetClassName()) end,'?')
        local root=safe(function() return c:GetRootWidget() end,nil)
        local ok,err=pcall(walk,root,layerName..'/'..class..'#'..i,0,true)
        if not ok then lines[#lines+1]='WALK ERROR '..tostring(err) end
      end
    end
  end
  lines[#lines+1]='END '..label..' widgets='..visited..(visited>=12000 and ' TRUNCATED' or '')
  write(table.concat(lines,'\n'))
end
registerForEvent('onInit',function() pcall(write,'VR scanner HUD inventory v1 (read only)','w') end)
registerForEvent('onUpdate',function(dt)
  local ok,err=pcall(function()
    local p=Game.GetPlayer(); if not p or Game.GetSystemRequestsHandler():IsGamePaused() then return end
    local bb=p:GetPlayerStateMachineBlackboard(); if not bb then return end
    local focus=bb:GetInt(GetAllBlackboardDefs().PlayerStateMachine.Vision)~=0
    if phase~=focus then phase=focus; elapsed=0 end
    elapsed=elapsed+math.max(0,math.min(0.1,tonumber(dt) or 0))
    if not focus and elapsed>=2 and not seen.normal then
      seen.normal=true; snapshot('NORMAL')
    elseif focus and elapsed>=2 and not seen.scanner then
      seen.scanner=true; snapshot('SCANNER +2s')
    elseif focus and elapsed>=6 and not seen.scannerLater then
      seen.scannerLater=true; snapshot('SCANNER +6s')
    end
  end)
  if not ok and retries<3 then retries=retries+1; pcall(write,'ERROR '..tostring(err)) end
end)
