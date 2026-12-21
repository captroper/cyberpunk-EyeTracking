-- Standalone Lua mock integration check, no game or CET required.
-- Invoke from repository root: lua tools/scanner_tests/rb_lock.lua
local callbacks={}
function registerForEvent(name,fn) callbacks[name]=fn end
local scannerVisible=true
local vision=1
local root={x=0,y=10,z=0}
local selected={hash='123'}
local entityPresent=true
local gaze={x=0,y=0,z=-1,w=1}
local nextPress=false
local available=true
local lastAim,lastAnchor
local logs={}
print=function(msg) logs[#logs+1]=msg end
Vector4={new=function(x,y,z,w) return {x=x,y=y,z=z,w=w} end}
Transform={new=function() return {position={x=0,y=0,z=0}} end}
CName={new=function(s) return s end}
function IsDefined(e) return e~=nil end
function VRLobbyActive() return false end
function VRStereoPreGame() return false end
function VRStereoOverlayOpen() return false end
function VRInteractionMenuOpen() return false end
function VRHandHolds() return false end
function VRInteractionGaze() return gaze end
function VRScannerAim(point) lastAim=point; return true end
function VRScannerHudAnchorAt(token,direction) lastAnchor={token=token,direction=direction}; return true end
function VRScannerLockPoll(enabled)
    if not enabled or not available then nextPress=false; return -1 end
    if nextPress then nextPress=false; return 1 end
    return 0
end
function VRMenuPointer()
    return {{},{},{},{},{},{},{x=0,y=0,z=0},{x=0,y=1,z=0}}
end
function VRReachAim() return true end
local bb={
    GetInt=function(_,k) if k=='vision' then return vision end; return 0 end,
    GetBool=function() return false end
}
local scannerBoard={
    GetBool=function() return scannerVisible end,
    GetEntityID=function() return selected end
}
local player={
    GetPlayerStateMachineBlackboard=function() return bb end,
    GetWorldPosition=function() return {x=0,y=0,z=0} end
}
local cam={
    GetActiveCameraWorldTransform=function(_,t) t.position={x=0,y=0,z=0} end,
    GetActiveCameraForward=function() return {x=0,y=1,z=0} end,
    GetActiveCameraRight=function() return {x=1,y=0,z=0} end
}
function GetAllBlackboardDefs()
    return { PlayerStateMachine={Vision='vision',Carrying='carrying',Takedown='takedown'},
      UI_Scanner={UIVisible='visible',ScannedObject='object'} }
end
local ent={
    GetWorldPosition=function() return root end,
    FindComponentByName=function() return nil end,
    GetHitRepresantationSlotComponent=function() return nil end
}
Game={
    GetPlayer=function() return player end,
    GetSystemRequestsHandler=function() return {IsGamePaused=function() return false end} end,
    GetMountedVehicle=function() return nil end,
    GetCameraSystem=function() return cam end,
    GetBlackboardSystem=function() return {Get=function() return scannerBoard end} end,
    FindEntityByID=function(id) if entityPresent and id==selected then return ent end end,
    VRInkLayer=function() return nil end
}
local mod=assert(loadfile('mods/cet/VRInteractionPointer/init.lua'))()
local function get(fn,name)
    for i=1,100 do
        local n,v=debug.getupvalue(fn,i)
        if n==name then return v,i end
        if not n then break end
    end
    error('missing upvalue '..name)
end
local function set(fn,name,value)
    local _,i=get(fn,name)
    debug.setupvalue(fn,i,value)
end
local update=callbacks.onUpdate
local tick=get(update,'tick')
set(update,'nextSettings',math.huge)
set(tick,'nativeAvailable',true)
set(tick,'manualEnabled',true)
set(tick,'eyeTracking',true)
set(tick,'mode',1)
set(tick,'visualEnabled',false)
local function run(dt) update(dt or 0.06); assert(not mod.status().error,mod.status().error) end
local function near(a,b) assert(math.abs(a-b)<0.001,tostring(a)..' != '..tostring(b)) end
local function press() nextPress=true; run() end
local function held() assert(mod.status().manualLocked) end
local function unlocked() assert(not mod.status().manualLocked) end

-- Ordinary reading assist still holds the initial 15m ray inside the cone.
run(); run(); run()
gaze={x=0.03,y=0,z=-0.99955,w=1}; run()
near(lastAim.x,0); near(lastAim.y,15); unlocked()
-- RB acquires the selected real world reference, not the 15m ray.
press(); held(); near(lastAim.y,10); near(lastAim.x,0)
local initialToken=lastAnchor.token
assert(initialToken>0)
-- Blink or looking away cannot break the manual lock; target movement follows.
gaze={x=0,y=0,z=0,w=0}
root={x=2,y=10,z=0}; run(); held(); near(lastAim.x,2)
assert(lastAnchor.token~=initialToken)
local movingToken=lastAnchor.token
root={x=2.05,y=10,z=0}; run(); held(); near(lastAim.x,2.05)
assert(lastAnchor.token==movingToken)
-- A second RB releases, and current gaze can take over again.
gaze={x=0.6,y=0,z=-0.8,w=1}; press(); unlocked()
assert(lastAim.x>8)
-- No selected entity -> ignored.
scannerVisible=false; press(); unlocked()
scannerVisible=true; root={x=0,y=10,z=0}; gaze={x=0,y=0,z=-1,w=1}
press(); held()
-- A temporary lost selection is tolerated, a persistent one releases.
scannerVisible=false; run(0.1); held(); run(0.1); held(); run(0.1); held(); run(0.1); unlocked()
scannerVisible=true; press(); held()
entityPresent=false; run(); unlocked()
entityPresent=true; press(); held()
vision=0; run(); unlocked()
assert(lastAim.w==0 and lastAnchor.token==0)
vision=1; press(); held()
available=false; run(); unlocked()
available=true; press(); held()
set(tick,'manualEnabled',false); run(); unlocked()
-- Controller-based targeting can also lock; no gaze anchoring in that mode.
set(tick,'manualEnabled',true); set(tick,'eyeTracking',false)
press(); held(); near(lastAim.y,10); assert(lastAnchor.token==0)
press(); unlocked(); near(lastAim.y,15)
io.write('PASS: automatic retention, RB toggle, entity movement, grace, input loss, close, settings, controller mode\n')
