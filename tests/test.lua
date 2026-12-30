dofile("tests/mock.lua"); function vis(o) while o do if not o.shown then return false end o=o.parent end return true end
local n=0; local function ok(c,m) n=n+1; if not c then error("FAIL "..m,2) end end
local function find(p) for _,t in ipairs(PRINTS) do if t:find(p) then return true end end end
local function E(ns,g) for _,e in ipairs(ns.Entries(true)) do if e.group==g and e.char.name==PLAYER then return e end end end
-- mage, mooncloth ready
KNOWN={[18560]=true}; ITEMS={[14256]=2}
local ns=load_addon(); dump("tests/out/empty.json"); run(30)
ok(E(ns,"mooncloth").ready,"ready"); ok(find("Mooncloth is ready on Moonmage"),"daily"); ok(SOUNDS==1,"sound")
PRINTS={}; run(3600); ok(#PRINTS==0,"once a day")
-- next day nag again
run(86400); ok(find("Mooncloth is ready"),"nag next day")
-- craft: estimate, then API truth
CDS[18560]=nil; fire(ns,"UNIT_SPELLCAST_SUCCEEDED","player","g",18560); local e=E(ns,"mooncloth"); ok(math.abs(e.left-95*3600)<2,"estimate")
run(1); ok(not E(ns,"mooncloth").ready,"not cleared") 
CDS[18560]={NOW,94*3600}; run(5); fire(ns,"SPELL_UPDATE_COOLDOWN"); run(3); e=E(ns,"mooncloth"); ok(math.abs(e.left-94*3600+9)<4,"api wins")
-- gcd ignored, secret ignored
CDS[18560]={NOW,1.5}; ns.Scan(); ok(E(ns,"mooncloth").left>3600,"gcd"); IN_COMBAT_SECRET=true; ns.Scan(); ok(E(ns,"mooncloth").left>3600,"secret"); IN_COMBAT_SECRET=false
CDS[18560]={NOW-100+2^32/1000,94*3600}; ns.Scan(); ok(math.abs(E(ns,"mooncloth").left-94*3600+100)<2,"wrap")
local savedLeft=E(ns,"mooncloth").left
-- druid logs in after 2h; clock (uptime) resets
run(7200); PRINTS={}; EPOCH=EPOCH+NOW-500; NOW=500
PLAYER,CLASS="Barkbear","DRUID"; KNOWN={[17187]=true,[17566]=true,[11479]=true}; ITEMS={[12359]=1}; CDS={[17187]={400,47*3600},[17566]={400,47*3600}}
ns=load_addon(); run(30)
ok(find("Nothing to craft right now. Next is Arcanite Bar on Barkbear"),"next line"); ok(#ns.Entries()==2,"two cards, hourly hidden"); ok(#ns.Entries(true)==3,"three known")
local m; for _,x in ipairs(ns.Entries()) do if x.group=="mooncloth" then m=x end end; ok(math.abs(m.left-(savedLeft-7230))<5,"cross char timer")
ns.CyclePick("Player-1-Barkbear","transmute"); ok(E(ns,"transmute").spell==17566,"cycle"); ns.CyclePick("Player-1-Barkbear","transmute"); ok(E(ns,"transmute").spell==17187,"cycle back")
dump("tests/out/cool.json")
-- live ready alert deferred by combat
PRINTS={}; COMBAT=true; CDS={}; run(47*3600); ok(not find("Arcanite Bar is ready"),"combat waits"); COMBAT=false; run(6); ok(find("Arcanite Bar is ready on Barkbear, but it needs materials"),"live alert")
dump("tests/out/ready.json")
-- snooze
local z; for _,o in ipairs(ALL) do if rawget(o,"snooze") then z=o.snooze end end
PRINTS={}; z.scripts.OnClick(z); run(3500); ok(not find("is ready"),"snoozed"); run(120); ok(find("Arcanite Bar is ready"),"back after snooze")
-- craft clears reminder, API says ready early
fire(ns,"UNIT_SPELLCAST_SUCCEEDED","player","g",17187); CDS={}; run(1); ns.Scan(); ok(not E(ns,"transmute").ready,"grace")
-- settings, compact, escape
ns.SetCompact(true); dump("tests/out/strip.json"); ns.SetCompact(false)
for _,o in ipairs(ALL) do if rawget(o,"glyph") and tostring(o.glyph.tex):find("BtnSettings") then S=o end end; S.scripts.OnClick(S); dump("tests/out/settings.json")
TransmuteReminderEscape:Hide(); ok(not TransmuteReminderFrame:IsShown(),"escape closes"); SlashCmdList.TRANSMUTEREMINDER(""); ok(TransmuteReminderFrame:IsShown(),"slash opens")
ns.SetCompact(true); ok(TransmuteReminderFrame:IsShown(),"compact keeps window")
SlashCmdList.TRANSMUTEREMINDER("debug"); SlashCmdList.TRANSMUTEREMINDER("test")
-- classic trade skill window on a client whose spell cooldown never reports
TransmuteReminderDB=nil; PLAYER="Newbie"; KNOWN={}; CDS={}; ns=load_addon(); run(2)
GetNumTradeSkills=function() return 2 end; GetTradeSkillInfo=function(i) if i==1 then return "H","header" end return "Spell17187","optimal" end; GetTradeSkillCooldown=function() return 5000 end
fire(ns,"TRADE_SKILL_SHOW"); run(40); ok(math.abs(E(ns,"transmute").left-5000)<45,"window cooldown kept")
-- hover handlers
for _,o in ipairs(ALL) do if o.kind=="Button" and o.shown and (rawget(o,"entry") or not rawget(o,"dial")) and o.scripts.OnEnter then o.scripts.OnEnter(o); if o.scripts.OnLeave then o.scripts.OnLeave(o) end end end
-- the real saved file from 0.1.0, two characters sharing a first name
GetNumTradeSkills=nil
TransmuteReminderDB={reminded={["Learoy-|mooncloth"]="x"},settings={},chars={["Learoy-"]={name="Learoy",realm="",class="DRUID",items={[14256]=0},pick={},show={},known={[18560]=true,[17187]=true},cds={mooncloth={expires=GetServerTime()+300000,duration=342000,seen=true},transmute={expires=GetServerTime()+160000,duration=169200,seen=true}}}}}
PLAYER,SURNAME,CLASS="Learoy","Oak","DRUID"; KNOWN={[17187]=true}; ITEMS={[12359]=9,[12363]=3}; CDS={}
ns=load_addon(); run(10)
local function count() local a=0 for _ in pairs(TransmuteReminderDB.chars) do a=a+1 end return a end
ok(count()==2 and #ns.Entries()==2,"druid split out"); 
SURNAME,CLASS="Frost","MAGE"; KNOWN={[18560]=true}; ITEMS={[14256]=6}; ns=load_addon(); run(10); ok(count()==2 and not TransmuteReminderDB.chars["Learoy-"],"old record gone")
SURNAME,CLASS="Oak","DRUID"; KNOWN={[17187]=true}; ITEMS={[12359]=9,[12363]=3}; ns=load_addon(); run(10)
ok(next(TransmuteReminderDB.reminded)==nil,"no stale reminder"); local e={} for _,x in ipairs(ns.Entries()) do e[x.group]=x end; dump("tests/out/two.json")
ok(e.mooncloth.mats[1].have==6 and e.mooncloth.char.class=="MAGE" and e.mooncloth.char.name=="Learoy Frost","mage mats seen from druid")
ok(e.transmute.mats[1].have==9 and e.transmute.char.class=="DRUID","druid mats"); ok(math.abs(e.mooncloth.left-300000)<60,"timer kept")
-- resize: grab the corner and pull
local g; for _,o in ipairs(ALL) do if rawget(o,"glyph") and tostring(o.glyph.tex):find("BtnGrip") and vis(o) then g=o end end
local R=TransmuteReminderFrame; CX,CY=100+R.w,500-R.h; g.scripts.OnMouseDown(g,"LeftButton"); CX,CY=100+R.w*1.5,500-R.h*1.5; g.scripts.OnUpdate(g); ok(math.abs(R:GetScale()-1.5)<.01,"scale "..R:GetScale())
ok(math.abs(TransmuteReminderDB.settings.left*1.5-100)<.01,"corner stays"); CX=5000; g.scripts.OnUpdate(g); ok(R:GetScale()==2,"max"); g.scripts.OnMouseUp(g); ok(g.scripts.OnUpdate==nil,"released")
g.scripts.OnClick(g); ok(R:GetScale()==1,"reset")
-- themes
ns.SetCompact(false); TransmuteReminderDB.chars["Player-1-LearoyFrost"].cds.mooncloth.expires=0; TransmuteReminderDB.reminded={}; run(30)
for _,t in ipairs(ns.Themes) do
 for f in pairs(t.files or {}) do local h=io.open("Media/Themes/"..t.key.."/"..f..".tga"); ok(h,"file "..t.key.."/"..f); h:close() end
 for k,v in pairs(t.colors or {}) do ok(ns.Theme.Colors[k] and #v==6,"colour "..t.key.."."..k) end
 ns.SetTheme(t.key); dump("tests/out/theme_"..t.key..".json") end
S=nil for _,o in ipairs(ALL) do if rawget(o,"glyph") and tostring(o.glyph.tex):find("BtnSettings") and vis(o) then S=o end end; S.scripts.OnClick(S); local function row(txt) for _,o in ipairs(ALL) do if rawget(o,"arrow") and o.label.text==txt and vis(o) then return o end end end
local function items() local r={} for _,o in ipairs(ALL) do if rawget(o,"hover") and rawget(o,"label") and vis(o) then r[#r+1]=o end end return r end
for _,k in ipairs{"Midnight","Parchment"} do ns.SetTheme(k); local r=row("Theme"); r.scripts.OnClick(r); ok(#items()==5,"menu lists all"); dump("tests/out/menu_"..k..".json"); r.scripts.OnClick(r); ok(#items()==0,"toggles shut") end
local r=row("Theme"); r.scripts.OnClick(r); local it=items()[3]; it.scripts.OnClick(it); ok(TransmuteReminderDB.settings.theme=="Fel" and #items()==0 and row("Theme").who.text=="Felfire","pick applies and closes"); ns.SetTheme("Parchment"); S.scripts.OnClick(S) ok(TransmuteReminderDB.settings.theme==ns.Themes[#ns.Themes].key,"theme saved")
print(n.." checks passed")
