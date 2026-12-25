
-- BEGIN HostAtlas 2
local originalRegions=SpawnRegions
function SpawnRegions()
    if isServer() and not HostAtlasRosterRegistered then
local PZHCore = {}
local C = PZHCore

function C.allowed(p)
    local r = p and p:getRole()
    return r and string.lower(r:getName()) == "admin" and
        r:hasCapability(Capability.SeePlayersConnected) and
        r:hasCapability(Capability.TeleportToCoordinates)
end

function C.fresh(stamp, now)
    return stamp and now >= stamp and now - stamp < 3000
end

local function integer(s, lo, hi)
    if type(s) ~= "string" or #s > 9 or not string.match(s, "^%-?%d+$") then return end
    local n = tonumber(s)
    if n and n >= lo and n <= hi then return n end
end

function C.xyz(x,y,z,b)
    x,y,z = integer(x,b[1],b[3]),integer(y,b[2],b[4]),integer(z,-32,31)
    if x and y and z then return "/teleportto "..x..","..y..","..z end
end

local function safe(s)
    return type(s)=="string" and #s>0 and not string.find(s,'[%c"\\;]')
end

function C.command(p,key,name)
    if not C.allowed(p) or not safe(name) or not safe(p:getUsername()) then return end
    local actions = {
        go={"/teleport",Capability.TeleportToPlayer},
        bring={"/teleportplayer",Capability.TeleportPlayerToAnotherPlayer},
        god={"/godmodplayer",Capability.ToggleGodModEveryone},
        hide={"/invisibleplayer",Capability.ToggleInvisibleEveryone},
        kick={"/kickuser",Capability.KickUser}
    }
    local action = actions[key]
    if not action or not action[2] or not p:getRole():hasCapability(action[2]) then return end
    local cmd = action[1]..' "'..name..'"'
    if key=="bring" then cmd=cmd..' "'..p:getUsername()..'"' end
    return cmd
end

local last = {}
local function receive(module,cmd,p,args)
    if module~="PZH" or cmd~="sync" or not PZHCore.allowed(p) then return end
    local id,now=p:getOnlineID(),getTimestampMs()
    if last[id] and now>=last[id] and now-last[id]<350 then return end
    last[id]=now
    local list,rows=getOnlinePlayers(),{}
    for i=0,list:size()-1 do
        local u=list:get(i)
        rows[#rows+1]={name=u:getUsername(),id=u:getOnlineID(),x=u:getX(),y=u:getY(),z=u:getZ()}
    end
    sendServerCommand(p,"PZH","roster",{rows=rows})
end
Events.OnClientCommand.Add(receive)
print("[PZH] server ready")

        HostAtlasRosterRegistered=true
    end
    return originalRegions()
end
-- END HostAtlas 2
