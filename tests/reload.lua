dofile("tests/mock.lua")
-- /reload on the mage: the first frame arrives 30 s after login fires, and the game has not loaded cooldowns or bags yet
local function saved() return {reminded={},settings={},chars={["Player-1-LearoyAsh"]={byID=true,name="Learoy Ash",class="MAGE",show={},pick={},known={[18560]=true},items={[14256]=6},cds={mooncloth={expires=GetServerTime()+230000,duration=342000,seen=true}}}}} end
PLAYER,SURNAME,CLASS="Learoy","Ash","MAGE"; KNOWN={[18560]=true}
local bad=0
for _,c in ipairs{{30,2},{30,8},{0,4},{60,1}} do
  CDS={}; ITEMS={}; PRINTS={}; TransmuteReminderDB=saved(); local ends=TransmuteReminderDB.chars["Player-1-LearoyAsh"].cds.mooncloth.expires
  local ns=load_addon(); NOW=NOW+c[1]; run(c[2])
  CDS={[18560]={NOW-1000,ends-GetServerTime()+1000}}; ITEMS={[14256]=6}; fire(ns,"SPELL_UPDATE_COOLDOWN"); fire(ns,"BAG_UPDATE_DELAYED"); run(60)
  local e=ns.Entries()[1]
  local false_alert; for _,p in ipairs(PRINTS) do if p:find("is ready") then false_alert=p end end
  if false_alert or e.ready or e.mats[1].have~=6 then bad=bad+1; print("FAIL jump "..c[1].." data after "..c[2], false_alert, e.ready, e.mats[1].have) end
end
-- cooldown data that never arrives must not end a saved timer; a real expiry still alerts
CDS={}; PRINTS={}; TransmuteReminderDB=saved(); local ns=load_addon(); run(3600); if ns.Entries()[1].ready then bad=bad+1 print("FAIL ended early") end
run(230000); local hit; for _,p in ipairs(PRINTS) do if p:find("Mooncloth is ready") then hit=true end end; if not hit then bad=bad+1 print("FAIL no real alert") end
print(bad==0 and "reload checks passed" or bad.." failed"); os.exit(bad==0 and 0 or 1)
