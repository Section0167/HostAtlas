if not isClient() or not isCoopHost() then return end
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

require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
require "ISUI/Maps/ISMapDefinitions"
require "ISUI/AdminPanel/ISAdminPanelUI"

local C=PZHCore
local Atlas=ISPanel:derive("PZHAtlas")
local Map=ISUIElement:derive("PZHMap")
local live=nil
local floor=math.floor
local mint={r=0.16,g=0.84,b=0.71,a=1}
local dark={r=0.045,g=0.085,b=0.115,a=1}
local function label(ui,s,x,y,color,font)
    local c=color or {r=0.9,g=0.94,b=0.97}
    ui:drawText(s,x,y,c.r,c.g,c.b,1,font or UIFont.Small)
end

function Map:instantiate()
    local j=UIWorldMap.new(self)
    self.javaObject=j
    self.mapAPI=j:getAPIv3()
    j:setX(self.x)
    j:setY(self.y)
    j:setWidth(self.width)
    j:setHeight(self.height)
end

function Map:prepare()
    local api=self.mapAPI
    MapUtils.initDefaultMapData(self)
    -- Build 42 world generation includes a huge empty margin outside Kentucky.
    api:setBoundsInSquares(0,0,19967,16127)
    MapUtils.initDefaultStreetData(self)
    MapUtils.initDefaultStyleV3(self)
    api:setBoolean("HideUnvisited",false)
    api:setBoolean("Isometric",false)
    api:setBoolean("Players",false)
    api:setBoolean("RemotePlayers",false)
    api:setBoolean("Symbols",false)
    api:resetView()
    self.bounds={api:getMinXInSquares(),api:getMinYInSquares(),api:getMaxXInSquares(),api:getMaxYInSquares()}
end

-- At zoom 12 a single viewport covers only about 9784 tiles vertically.
-- Align two native map views at the same scale for the Kentucky overview.
function Atlas:overview()
    self.wide=true
    self.follow=false
    self.map:setHeight(self.half)
    self.south:setVisible(true)
    local a,b=self.map.mapAPI,self.south.mapAPI
    a:setZoom(12)
    b:setZoom(12)
    self:align(9983.5,8063.5)
end

function Atlas:align(x,y)
    local a,b=self.map.mapAPI,self.south.mapAPI
    -- The north view still reports its previous height for one frame after zoom.
    -- The south view always stays at half height and zoom 12.
    local offset=self.half/(2*b:getWorldScale())
    a:centerOn(x,y-offset)
    b:centerOn(x,y+offset)
end

function Atlas:detail(x,y,zoom)
    self.wide=false
    self.south:setVisible(false)
    self.map:setHeight(2*self.half)
    self.map.mapAPI:setZoom(zoom)
    self.map.mapAPI:centerOn(x,y)
end

function Map:onMouseWheel(delta)
    local p,a,x,y=self.parent,self.mapAPI,self:getMouseX(),self:getMouseY()
    if p.wide then
        if delta<0 then p:detail(a:uiToWorldX(x,y),a:uiToWorldY(x,y),12) end
        return true
    elseif delta>0 and a:getZoomF()<=12 then
        p:overview()
        return true
    end
    self.mapAPI:zoomAt(self:getMouseX(),self:getMouseY(),delta)
    return true
end

function Map:onMouseDown(x,y)
    local api=self.mapAPI
    self.drag={x=api:uiToWorldX(x,y),y=api:uiToWorldY(x,y)}
    self.parent.follow=false
    return true
end

function Map:onMouseMove(dx,dy)
    if not self.drag then return end
    local a,x,y=self.mapAPI,self:getMouseX(),self:getMouseY()
    local wx=a:getCenterWorldX()+self.drag.x-a:uiToWorldX(x,y)
    local wy=a:getCenterWorldY()+self.drag.y-a:uiToWorldY(x,y)
    if self.parent.wide then
        local offset=self.height/(2*self.parent.south.mapAPI:getWorldScale())
        self.parent:align(wx,wy+(self==self.parent.map and offset or -offset))
    else
        a:centerOn(wx,wy)
    end
    return true
end
function Map:onMouseUp() self.drag=nil return true end
Map.onMouseUpOutside=Map.onMouseUp

function Map:onRightMouseDown(x,y)
    local a=self.mapAPI
    self.parent:pin(floor(a:uiToWorldX(x,y)),floor(a:uiToWorldY(x,y)),0)
    return true
end
function Map:onRightMouseUp() return true end

function Map:mark(x,y,name,r,g,b)
    local a=self.mapAPI
    local u,v=floor(a:worldToUIX(x,y)),floor(a:worldToUIY(x,y))
    if u<0 or v<0 or u>=self.width or v>=self.height then return end
    u=math.min(self.width-7,math.max(7,u))
    v=math.min(self.height-7,math.max(7,v))
    self:drawRect(u-6,v-6,12,12,1,0.02,0.05,0.07)
    self:drawRect(u-4,v-4,8,8,1,r,g,b)
    local w=getTextManager():MeasureStringX(UIFont.Small,name)+14
    local left=math.max(0,math.min(self.width-w,u+8))
    local top=math.max(0,math.min(self.height-23,v-25))
    for i=1,#self.labels do
        local used=self.labels[i]
        if left<used.right and left+w>used.left and math.abs(top-used.top)<24 then
            top=used.top+24
        end
    end
    if top+23>self.height then top=math.max(0,v-50-24*#self.labels) end
    self.labels[#self.labels+1]={left=left,right=left+w,top=top}
    self:drawRect(left,top,w,23,0.94,0.03,0.06,0.09)
    self:drawText(name,left+7,top+2,r,g,b,1,UIFont.Small)
end

function Map:render()
    self.labels={}
    local panel=self.parent
    for _,u in ipairs(panel.rows) do
        local chosen=u.name==panel.selected
        self:mark(u.x,u.y,u.name.."  Z"..floor(u.z),chosen and 1 or 0.22,chosen and 0.78 or 1,chosen and 0.25 or 0.86)
    end
    local x,y=tonumber(panel.xBox:getText()),tonumber(panel.yBox:getText())
    if x and y and x>=self.bounds[1] and x<=self.bounds[3] and y>=self.bounds[2] and y<=self.bounds[4] then
        self:mark(x,y,"TP",1,0.43,0.32)
    end
end

function Atlas:pin(x,y,z)
    self.xBox:setText(tostring(x))
    self.yBox:setText(tostring(y))
    self.zBox:setText(tostring(z))
    self.pending=nil
    self.note="Kiem tra tang va mat dat truoc khi TP."
end
function Atlas:close()
    self:setVisible(false)
    self:removeFromUIManager()
    live=nil
    C.window=nil
end

function Atlas:target()
    for _,u in ipairs(self.rows) do
        if u.name==self.selected and u.id==self.selectedId then return u end
    end
end
function Atlas:refresh(rows)
    self.rows=rows
    table.sort(rows,function(a,b) return a.name<b.name end)
    if self.selected and not self:target() then self.selected=nil self.selectedId=nil self.follow=false self.pending=nil end
    self.page=math.max(0,math.min(self.page,math.ceil(#rows/self.limit)-1))
    for i,btn in ipairs(self.slots) do
        local u=rows[self.page*self.limit+i]
        btn:setVisible(u~=nil)
        if u then
            btn.user=u
            local title=u.name
            while #title>0 and getTextManager():MeasureStringX(UIFont.Small,title)>144 do
                title=string.sub(title,1,-2)
            end
            btn:setTitle(title.."   "..floor(u.x).." / "..floor(u.y).." / "..floor(u.z))
            btn.backgroundColor=u.name==self.selected and {r=0.1,g=0.4,b=0.38,a=1} or dark
        end
    end
end

local panels={ITEMLIST="AddItem",CHECKSTATS="CanSeePlayersStats",CLIMATE="ClimateManager",
    SANDBOX="SandboxOptions",SEEUSERS="SeeNetworkUsers",MINISCOREBOARD="SeePlayersConnected"}
function Atlas:click(btn)
    local p=getPlayer()
    if not C.allowed(p) then self:close() return end
    local k,a,u=btn.key,self.map.mapAPI,self:target()
    if k=="close" then self:close() return end
    if k=="row" then
        self.selected,self.selectedId=btn.user.name,btn.user.id
        self.follow=true
        self.pending=nil
        self:refresh(self.rows)
        self:detail(btn.user.x,btn.user.y,math.max(15,a:getZoomF()))
        return
    end
    if k=="prev" or k=="next" then
        self.page=self.page+(k=="next" and 1 or -1)
        self:refresh(self.rows)
        return
    end
    if k=="all" then self:overview() return end
    if k=="me" then self.follow=false self:detail(p:getX(),p:getY(),16) return end
    if k=="back" then
        if self.origin then self:pin(self.origin.x,self.origin.y,self.origin.z)
        else self.note="Chua co diem quay lai." end
        return
    end
    if k=="admin" then
        self:close()
        if ISAdminPanelUI.instance then ISAdminPanelUI.instance:close() end
        local ui=ISAdminPanelUI:new(100,80,350,400)
        ui:initialise()
        ui:addToUIManager()
        return
    end
    if k=="ADMINPOWER" or panels[k] then
        if panels[k] and not p:getRole():hasCapability(Capability[panels[k]]) then self.note="Thieu quyen." return end
        self:close()
        local ui=ISAdminPanelUI.instance
        local created=not ui
        if created then
            ui=ISAdminPanelUI:new(100,80,350,400)
            ui:initialise()
        end
        ui:onOptionMouseDown({internal=k},0,0)
        if created then ui:close() end
        return
    end
    local cmd
    if k=="xyz" then
        cmd=C.xyz(self.xBox:getText(),self.yBox:getText(),self.zBox:getText(),self.map.bounds)
        if not cmd then self.note="Sai XYZ, ngoai ban do hoac Z ngoai -32..31." return end
        local size=getCellSizeInSquares()
        local cell=floor(tonumber(self.xBox:getText())/size).."_"..floor(tonumber(self.yBox:getText())/size)
        local dirs,found=getLotDirectories(),false
        for i=0,dirs:size()-1 do
            if fileExists("media/maps/"..dirs:get(i).."/"..cell..".lotheader") then found=true break end
        end
        if not found then self.note="O nay nam ngoai vung choi. Chon lai diem TP." return end
    else
        if not u or not C.fresh(self.stamp,getTimestampMs()) then self.note="Chon nguoi dang online." return end
        if u.name==p:getUsername() and (k=="kick" or k=="bring" or k=="go") then self.note="Hay chon nguoi khac." return end
        cmd=C.command(p,k,u.name)
        if not cmd then self.note="Thieu quyen hoac ten khong hop le." return end
    end
    if (k=="xyz" or k=="go") and p:getVehicle() then self.note="Xuong xe truoc khi TP." return end
    local now=getTimestampMs()
    if self.pending~=cmd or now>self.untilTime then
        self.pending=cmd
        self.untilTime=now+4500
        self.note="Bam lai trong 4,5 giay de xac nhan "..cmd
        return
    end
    if k=="xyz" or k=="go" then
        C.origin={x=floor(p:getX()),y=floor(p:getY()),z=floor(p:getZ())}
        self.origin=C.origin
    end
    self.pending=nil
    SendCommandToServer(cmd)
    self.note="Da gui "..cmd
end

function Atlas:button(x,y,w,title,key)
    local b=ISButton:new(x,y,w,28,title,self,Atlas.click)
    b:initialise()
    b.key=key
    b.backgroundColor=dark
    b.backgroundColorMouseOver={r=0.07,g=0.36,b=0.36,a=1}
    b.borderColor={r=0.18,g=0.29,b=0.33,a=1}
    self:addChild(b)
    return b
end

function Atlas:field(x,w,s)
    local box=ISTextEntryBox:new(s,x,self.base+123,w,28)
    box:initialise()
    self:addChild(box)
    return box
end

function Atlas:createChildren()
    self.openedAt=getTimestampMs()
    self.rows,self.page,self.slots={},0,{}
    self.note="Chuot phai chon diem TP. Keo va lan de xem."
    self.origin=C.origin
    self.backgroundColor={r=0.02,g=0.045,b=0.065,a=1}
    self.half=floor((self.height-96)/2)
    self.map=Map:new(8,50,self.width-370,self.half)
    self.south=Map:new(8,50+self.half,self.width-370,self.half)
    for _,view in ipairs({self.map,self.south}) do
        view:initialise()
        self:addChild(view)
        view:prepare()
    end
    self:overview()
    local x=self.width-352
    self:button(12,11,126,"Toan ban do","all")
    self:button(144,11,104,"Vi tri toi","me")
    self:button(x+246,11,92,"Dong   F6","close")
    self:button(x+246,53,44,"<","prev")
    self:button(x+294,53,44,">","next")
    self.limit=math.max(1,floor((self.height-478)/31))
    for i=1,self.limit do
        self.slots[i]=self:button(x,86+(i-1)*31,338,"","row")
    end
    self:refresh({})
    self.base=self.height-359
    local y=self.base
    self:button(x,y,165,"TP den nguoi","go")
    self:button(x+172,y,166,"Keo ve day","bring")
    self:button(x,y+33,108,"Bat tu","god")
    self:button(x+114,y+33,110,"Tang hinh","hide")
    self:button(x+230,y+33,108,"Kick","kick").backgroundColor={r=0.36,g=0.12,b=0.1,a=1}
    self.xBox=self:field(x,111,"")
    self.yBox=self:field(x+117,111,"")
    self.zBox=self:field(x+234,104,"0")
    self:button(x,y+157,165,"Diem truoc","back")
    self:button(x+172,y+157,166,"TP toa do","xyz").backgroundColor={r=0.03,g=0.39,b=0.34,a=1}
    local buttons={{"Quyen ca nhan","ADMINPOWER"},{"Kho vat pham","ITEMLIST"},
        {"Chi so","CHECKSTATS"},{"Thoi tiet","CLIMATE"},{"Sandbox","SANDBOX"},
        {"Nguoi dung","SEEUSERS"},{"Danh sach","MINISCOREBOARD"},{"Tat ca cong cu","admin"}}
    for i,item in ipairs(buttons) do
        self:button(x+((i-1)%2)*172,y+218+floor((i-1)/2)*33,166,item[1],item[2])
    end
end

function Atlas:render()
    local x,y=self.width-352,self.base
    local now=getTimestampMs()
    label(self,"HOST  /  ATLAS",x,11,mint,UIFont.Large)
    label(self,"ONLINE   "..#self.rows.."     /     Trang "..(self.page+1),x,56,mint)
    local target=self:target()
    label(self,target and ("DANG CHON   /   "..target.name) or "Chon mot nguoi trong danh sach",x,y-25,mint)
    label(self,"X",x,y+95,mint)
    label(self,"Y",x+117,y+95,mint)
    label(self,"Z  /  Tang",x+234,y+95,mint)
    label(self,"QUAN TRI",x,y+193,mint)
    local ok=C.fresh(self.stamp,now)
    label(self,ok and "LIVE" or "Dang cho server...",260,15,ok and mint or nil)
    label(self,self.note,14,self.height-34)
    local view=self.wide and self.map:getMouseY()>=self.half and self.south or self.map
    local a=view.mapAPI
    local mx,my=view:getMouseX(),view:getMouseY()
    if mx>=0 and my>=0 and mx<view.width and my<view.height then
        label(self,"X "..floor(a:uiToWorldX(mx,my)).."   Y "..floor(a:uiToWorldY(mx,my)),self.width-538,15,mint)
    end
    if self.pending and now>self.untilTime then self.pending=nil self.note="Het thoi gian xac nhan." end
end

function Atlas:update()
    local now=getTimestampMs()
    if not isClient() or not C.allowed(getPlayer()) then self:close() return end
    if not self.poll or now-self.poll>=500 then
        self.poll=now
        sendClientCommand(getPlayer(),"PZH","sync",{})
    end
    if not self.stamp and now-self.openedAt>6000 and not self.pending then
        self.note="Khong nhan vi tri. Kiem tra cau hinh Host Atlas trong _spawnregions.lua."
    end
    if not C.fresh(self.stamp,now) and #self.rows>0 then
        self:refresh({})
        self.note="Mat cap nhat tu server. Dang thu lai..."
    end
    local u=self:target()
    if self.follow and u then self.map.mapAPI:centerOn(u.x,u.y) end
end

function C.open()
    if not isClient() or not C.allowed(getPlayer()) then return end
    if live then live:close() return end
    local w,h=getCore():getScreenWidth(),getCore():getScreenHeight()
    local ui=Atlas:new(0,0,w,h)
    ui:initialise()
    ui:addToUIManager()
    ui:setVisible(true)
    live=ui
    C.window=ui
    return ui
end

Events.OnServerCommand.Add(function(m,c,t)
    if m=="PZH" and c=="roster" and live and C.allowed(getPlayer()) then
        live.stamp=getTimestampMs()
        live:refresh(t.rows or {})
    end
end)
local grantDeadline=nil
Events.OnTick.Add(function()
    if not grantDeadline then return end
    if not isClient() or not getPlayer() or getTimestampMs()>grantDeadline then
        grantDeadline=nil
    elseif C.allowed(getPlayer()) then
        grantDeadline=nil
        if not live then C.open() end
    end
end)
local shortcut
local function toggleAtlas(key)
    if key~=Keyboard.KEY_F6 or not isClient() or not isCoopHost() or not getPlayer() then return end
    local p=getPlayer()
    if C.allowed(p) then
        grantDeadline=nil
        C.open()
    elseif not grantDeadline then
        local n=p:getUsername()
        if n and not string.find(n,'[%c"\\;]') then
            SendCommandToServer('/setaccesslevel "'..n..'" admin')
            grantDeadline=getTimestampMs()+8000
        end
    end
end
Events.OnKeyPressed.Add(toggleAtlas)
local function positionShortcut()
    if shortcut then
        shortcut:setX(getCore():getScreenWidth()-154)
        shortcut:setY(getCore():getScreenHeight()-64)
    end
end
local function openShortcut()
    toggleAtlas(Keyboard.KEY_F6)
end
shortcut=ISButton:new(10,10,128,32,"ATLAS   /   F6",C,openShortcut)
shortcut:initialise()
shortcut.backgroundColor=dark
shortcut.borderColor=mint
shortcut:addToUIManager()
positionShortcut()
Events.OnResolutionChange.Add(positionShortcut)
Events.OnDisconnect.Add(function()
    if live then live:close() end
    if shortcut then shortcut:removeFromUIManager() shortcut=nil end
    grantDeadline=nil
    C.origin=nil
end)
print("[PZH] F6 ready")
