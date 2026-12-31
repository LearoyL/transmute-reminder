-- strict mock: unknown methods raise
NOW=1000; EPOCH=1798000000; COMBAT=false; CDS={}; KNOWN={}; ITEMS={}; PRINTS={}; SOUNDS=0; IN_COMBAT_SECRET=false
PLAYER,CLASS="Moonmage","MAGE"
local timers={}; ALL={}
function GetTime() return NOW end
function GetServerTime() return math.floor(EPOCH+NOW) end
time=GetServerTime
local od=os.date; date=function(f,t) return od("!"..f,t or GetServerTime()) end
local gid=0
local function obj(kind,parent) gid=gid+1; local o={kind=kind,parent=parent,id=gid,shown=true,points={},scripts={},alpha=1,level=parent and (parent.level or 0)+1 or 0,events={}}; ALL[#ALL+1]=o; return o end
local M={}
local nop={"SetToplevel","SetMovable","SetClampedToScreen","RegisterForDrag","EnableMouse","RegisterForClicks","EnableMouseWheel","SetHideCountdownNumbers","SetDrawEdge","SetDrawBling","SetSmoothing","SetStartDelay","SetOrder","SetDuration","SetDegrees","SetOffset","SetLooping","SetFromAlpha","SetToAlpha","StartMoving","StopMovingOrSizing","SetScriptX"}
for _,n in ipairs(nop) do M[n]=function() end end
function M:SetSize(w,h) self.w,self.h=w,h end function M:SetWidth(w) self.w=w end function M:GetWidth() return self.w or 140 end
function M:SetPoint(p,...) local a={...}; local rel,rp,x,y
 if type(a[1])=="table" then rel=a[1]; if type(a[2])=="string" then rp,x,y=a[2],a[3],a[4] else rp,x,y=p,a[2],a[3] end else rel=self.parent; if type(a[1])=="string" then error"x" end rp,x,y=p,a[1],a[2] end
 for i,q in ipairs(self.points) do if q[1]==p then table.remove(self.points,i) break end end
 self.points[#self.points+1]={p,rel and rel.id or 0,rp,x or 0,y or 0} end
function M:ClearAllPoints() self.points={} end
function M:SetAllPoints(r) r=r or self.parent; self.points={{"TOPLEFT",r.id,"TOPLEFT",0,0},{"BOTTOMRIGHT",r.id,"BOTTOMRIGHT",0,0}} end
local function vis(o) while o do if not o.shown then return false end o=o.parent end return true end
function M:Show() if not self.shown then self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end end
function M:Hide() if self.shown then self.shown=false; if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function M:SetShown(b) if b then self:Show() else self:Hide() end end
function M:IsShown() return self.shown end
function M:SetFrameStrata(s) self.strata=s end function M:SetAlpha(a) self.alpha=a end
function M:GetFrameLevel() return self.level end function M:SetFrameLevel(n) self.level=n end
function M:SetScript(n,f) self.scripts[n]=f end function M:GetScript(n) return self.scripts[n] end
function M:GetLeft() return 100/(self.scale or 1) end M.GetTop=function(self) return 500/(self.scale or 1) end M.GetCenter=function() return 0,0 end M.GetEffectiveScale=function(self) return self.scale or 1 end function M:GetScale() return self.scale or 1 end function M:SetScale(x) self.scale=x end function M:GetHeight() return self.h or 140 end
function M:SetTextScale(x) self.tscale=x end function M:GetUnboundedStringWidth() return #(self.text or "")*self.size*.52 end function M:IsMouseOver() return false end function M:SetRotation(r) self.rot=r end function M:SetClipsChildren() self.clip=true end
local function mk(o) return setmetatable(o,{__index=function(t,k) local v=M[k]; if v==nil and type(k)=="string" and k:match("^[A-Z]") then error("no method "..k,2) end return v end}) end
function M:CreateTexture(_,l) local o=mk(obj("Texture",self)); o.layer=l; return o end
function M:CreateMaskTexture() local o=mk(obj("Mask",self)); return o end
function M:CreateFontString(_,l) local o=mk(obj("Font",self)); o.layer=l; return o end
function M:CreateAnimationGroup() local o=mk(obj("AG",self)); return o end
function M:CreateAnimation() return mk(obj("Anim",self)) end
function M:Play() self.playing=true end function M:Stop() self.playing=false end function M:IsPlaying() return self.playing==true end function M:Pause() self.playing=false end
function M:SetTexture(t) self.tex=t end function M:SetVertexColor(r,g,b,a) self.col={r,g,b,a or 1} end function M:SetBlendMode(b) self.blend=b end
function M:SetTexCoord(...) self.uv={...} end function M:SetDesaturation(d) self.desat=d end function M:AddMaskTexture(m) self.mask=true end function M:SetDrawLayer(l,s) self.layer=l self.sub=s end
function M:SetFont(p,s) assert(p) self.font=p self.size=s return true end function M:GetFont() return self.font end function M:SetShadowColor(r,g,b,a) self.sh=a end function M:SetShadowOffset() end function M:SetWordWrap(b) self.wrap=b end
function M:SetText(t) self.text=t end function M:SetTextColor(r,g,b) self.col={r,g,b,1} end function M:SetJustifyH(j) self.just=j end
function M:SetSwipeTexture(t) self.swipe=t end function M:SetSwipeColor(r,g,b) self.col={r,g,b,1} end function M:SetReverse() end function M:SetCooldown(s,d) assert(s>0) self.frac=(NOW-s)/d end
function M:RegisterEvent(e) self.events[e]=true end M.RegisterUnitEvent=M.RegisterEvent function M:UnregisterEvent(e) self.events[e]=nil end
function M:SetOwner() end function M:AddLine(t) assert(t) end function M:AddDoubleLine(a,b) assert(a and b) end function M:IsOwned() return true end
function CreateFrame(k,n,p,t) local o=mk(obj(k,p)); if n then _G[n]=o end return o end
UIParent=CreateFrame("Frame"); UIParent.w,UIParent.h=1000,700; UIParent.isRoot=true
Minimap=CreateFrame("Frame",nil,UIParent); Minimap:SetSize(140,140); Minimap:SetPoint("TOPRIGHT",-20,-20)
GameTooltip=CreateFrame("Frame"); UISpecialFrames={}; SlashCmdList={}; STANDARD_TEXT_FONT="STD"
RAID_CLASS_COLORS={MAGE={r=.25,g=.78,b=.92},DRUID={r=1,g=.49,b=.04}}
DEFAULT_CHAT_FRAME={AddMessage=function(_,t) PRINTS[#PRINTS+1]=t end}
function GetPhysicalScreenSize() return 1920,1080 end function UnitName() return PLAYER,SURNAME end function UnitGUID() return "Player-1-"..PLAYER..(SURNAME or "") end function UnitClass() return CLASS,CLASS end function GetRealmName() return "Realm" end
function GetCursorPosition() return CX,CY end function InCombatLockdown() return COMBAT end function PlaySound() SOUNDS=SOUNDS+1 end
wipe=function(t) for k in pairs(t) do t[k]=nil end end
SECRET=setmetatable({},{__lt=function() error"secret" end,__sub=function() error"secret" end}); function issecretvalue(v) return v==SECRET end
C_Timer={After=function(d,f) timers[#timers+1]={NOW+d,f} end,NewTicker=function(d,f) local function g() f(); C_Timer.After(d,g) end C_Timer.After(d,g) end}
C_Spell={GetSpellCooldown=function(s) if IN_COMBAT_SECRET then return {startTime=SECRET,duration=SECRET} end local c=CDS[s]; if not c then return {startTime=0,duration=0} end return {startTime=c[1],duration=c[2]} end,GetSpellTexture=function() return "ico" end,GetSpellName=function(s) return "Spell"..s end}
C_Item={GetItemCount=function(i) return ITEMS[i] or 0 end,GetItemIconByID=function(i) return "item"..i end,GetItemNameByID=function() end}
function IsPlayerSpell(s) return KNOWN[s] or false end
function run(sec) local stop=NOW+sec; while true do local bi; for i,t in ipairs(timers) do if t[1]<=stop and (not bi or t[1]<timers[bi][1]) then bi=i end end if not bi then break end local t=table.remove(timers,bi); NOW=math.max(NOW,t[1]); t[2]() end NOW=stop end
function fire(ns,e,...) if ns.events.events[e] then ns.events.scripts.OnEvent(ns.events,e,...) end end
function load_addon() for _,o in ipairs(ALL) do if (o.parent==UIParent and o~=Minimap) or o.parent==Minimap then o.shown=false end end timers={}; UISpecialFrames={}; local ns={}; for _,f in ipairs{"Data","Core","Themes","Theme","UI","Reminder"} do assert(loadfile(""..f..".lua"))("TransmuteReminder",ns) end
 fire(ns,"ADDON_LOADED","TransmuteReminder"); fire(ns,"PLAYER_LOGIN"); fire(ns,"PLAYER_ENTERING_WORLD"); return ns end
local function js(v) local t=type(v) if t=="table" then if #v>0 or next(v)==nil then local r={} for i,x in ipairs(v) do r[i]=js(x) end return "["..table.concat(r,",").."]" end local r={} for k,x in pairs(v) do r[#r+1]=string.format("%q:",k)..js(x) end return "{"..table.concat(r,",").."}" elseif t=="string" then return '"'..v:gsub('\\','/'):gsub('"','')..'"' else return tostring(v) end end
function dump(file) local out={} for _,o in ipairs(ALL) do if o.kind~="AG" and o.kind~="Anim" and o.kind~="Mask" then out[#out+1]={id=o.id,kind=o.kind,parent=o.parent and o.parent.id or 0,shown=o.shown,points=o.points,w=o.w or 0,h=o.h or 0,level=o.level,layer=o.layer or "ARTWORK",sub=type(o.sub)=="number" and o.sub or 0,tex=tostring(o.tex or ""),col=o.col or {1,1,1,1},alpha=o.alpha,blend=o.blend or "",uv=o.uv or {0,1,0,1},mask=o.mask or false,desat=o.desat or 0,font=o.font or "",size=o.size or 0,text=o.text or "",just=o.just or "",wrap=o.wrap~=false,frac=o.frac or 0,swipe=o.swipe or "",clip=o.clip or false,sh=o.sh or 1,rot=o.rot or 0,strata=o.strata or ""} end end local f=io.open(file,"w") f:write(js(out)) f:close() end
