-- Cooldown tools (Salt Shaker and similar) and the Dedicated Study perk.
dofile("tests/mock.lua")
local n=0; local function ok(c,m) n=n+1; if not c then error("FAIL "..m,2) end end
local H=3600
local SKILL,TOYS,ITEMCD,PERK={}, {}, {}, false
C_SkillInfo={GetSkillLineInfoByID=function(l) return SKILL[l] and {rank=SKILL[l]} or nil end}
PlayerHasToy=function(i) return TOYS[i] or false end
C_Item.GetItemCooldown=function(i) local c=ITEMCD[i]; if IN_COMBAT_SECRET then return SECRET,SECRET,SECRET end; if c then return c[1],c[2],true end return 0,0,true end
C_Traits={GetConfigIDByTreeID=function(t) return t==1187 and 7 or nil end,GetNodeInfo=function(c,i) return {entryIDsWithCommittedRanks=(PERK and i==110284) and {1} or {}} end}
local function get(ns,g) for _,e in ipairs(ns.Entries(true)) do if e.group==g and e.char.name:find(SURNAME) then return e end end end
local function said(p) for _,t in ipairs(PRINTS) do if t:find(p,1,true) then return true end end end
local function use(ns,spell) fire(ns,"UNIT_SPELLCAST_SUCCEEDED","player","g",spell) end

-- leatherworker carrying a ready Salt Shaker and salt
PLAYER,SURNAME,CLASS="Learoy","Hide","DRUID"; SKILL={[165]=300}; ITEMS={[15846]=1,[8150]=5}
local ns=load_addon(); run(40)
local e=get(ns,"saltshaker"); ok(e and e.ready and e.enough and ns.IsShown(e.char,"saltshaker"),"shaker tracked"); ok(said("Salt Shaker is ready on Learoy Hide"),"shaker reminder")
ok(ns.Verb(e.craft)=="use","verb")
-- used: the item carries the cooldown, the spell reports none
use(ns,19566); ITEMCD={[15846]={NOW,71*H}}; ITEMS[8150]=4; fire(ns,"BAG_UPDATE_COOLDOWN"); run(5)
e=get(ns,"saltshaker"); ok(math.abs(e.left-71*H)<10 and e.mats[1].have==4,"shaker timer")
ITEMCD={[15846]={NOW,70*H}}; ns.Scan(); ok(math.abs(get(ns,"saltshaker").left-70*H)<3,"game time wins over the guess")
IN_COMBAT_SECRET=true; ns.Scan(); ok(get(ns,"saltshaker").left>69*H,"hidden values ignored"); IN_COMBAT_SECRET=false
-- reload with empty answers keeps the card and the timer
ITEMS={}; ITEMCD={}; PRINTS={}; ns=load_addon(); NOW=NOW+30; run(60); ok(get(ns,"saltshaker") and get(ns,"saltshaker").left>69*H and not said("is ready"),"reload keeps timer")
-- timer over and the shaker is gone: card goes
run(71*H); ns.Scan(); ok(not get(ns,"saltshaker"),"sold shaker dropped"); ITEMS={[15846]=1}; ns.Scan(); ok(get(ns,"saltshaker"),"found again")
-- an engineer who makes shakers to sell but can't use them
SURNAME="Cog"; SKILL={[202]=300}; ITEMS={[15846]=3}; ITEMCD={}; ns=load_addon(); run(10); ok(not get(ns,"saltshaker"),"needs leatherworking")
C_Spell.GetSpellName=function(s) return s==19566 and "Salt Shaker" or "Spell"..s end
GetNumTradeSkills=function() return 1 end; GetTradeSkillInfo=function() return "Salt Shaker","optimal" end; fire(ns,"TRADE_SKILL_SHOW"); run(5); ok(not get(ns,"saltshaker"),"recipe is not the tool"); GetNumTradeSkills=nil
use(ns,19567); ok(not get(ns,"saltshaker"),"making one is not using one")
-- Snowmaster as a toy: only for engineers
TOYS={[17716]=true}; ns.Scan(); ok(get(ns,"snowmaster"),"toy for engineer"); SURNAME="Hide"; SKILL={[165]=300}; ITEMS={}; ns=load_addon(); run(10); ok(not get(ns,"snowmaster"),"toy not for others")
-- short tool starts hidden
SURNAME="Anvil"; SKILL={[164]=200}; ITEMS={[8703]=1}; ns=load_addon(); run(10); e=get(ns,"signet"); ok(e and not ns.IsShown(e.char,"signet"),"signet hidden at first")
-- a trinket that was just equipped is locked for 30 seconds, which is not its cooldown
ITEMCD={[8703]={NOW,30}}; ns.Scan(); ok(get(ns,"signet").ready,"equip lock ignored")
-- Dedicated Study through the Legacy tree
ok(not get(ns,"study"),"no perk"); PERK=true; ns.Scan(); e=get(ns,"study"); ok(e and #e.mats==0 and e.enough,"perk found")
use(ns,1225469); CDS[1225469]={NOW,23*H}; run(5); ok(math.abs(get(ns,"study").left-23*H)<10,"study timer")
-- a client without these functions still loads
C_SkillInfo,C_Traits,PlayerHasToy,C_Item.GetItemCooldown=nil,nil,nil,nil; ns=load_addon(); run(30); ns.Refresh()
SlashCmdList.TRANSMUTEREMINDER("debug")
dump("tests/out/tools.json")
local small; for _,o in ipairs(ALL) do if o.kind=="Font" and o.text=="Snowmaster 9000" and o.tscale and o.tscale<1 then small=true end end; ok(small,"long banner name shrinks")
print(n.." tool checks passed")
