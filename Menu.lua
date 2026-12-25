local prepare=...
if AtlasMenuReady or not checkServerName or not CoopOptionsScreen then return false end
local check=checkServerName
checkServerName=function(name)
    local err=check(name)
    if not err and CoopConnection and name==CoopConnection.servername then
        if not prepare(name) then
            return "Host Atlas: kiem tra file _spawnregions.lua va quyen ghi thu muc Server."
        end
    end
    return err
end
AtlasMenuReady=true
print("[Atlas] menu ready")
return true
