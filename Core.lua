-- Tracking: which crafts each character knows, when each cooldown ends, and what is in the bags.
-- Everything is saved with server time, so any character can show every other character's timers.
local ADDON, ns = ...

local Crafts, Groups = ns.Crafts, ns.Groups
local db, me, myKey
local listeners = {}

ns.DefaultSettings = { daily = true, alert = true, sound = true, minimap = true, minimapAngle = 200, compact = false }

function ns.OnChange(fn) listeners[#listeners + 1] = fn end
local function changed() for _, fn in ipairs(listeners) do fn() end end
ns.Changed = changed

function ns.Print(text) DEFAULT_CHAT_FRAME:AddMessage("|cffe8b84aTransmute Reminder|r " .. text) end
function ns.DB() return db end
function ns.MyKey() return myKey end

-- This client hides some values from addons during combat. Hidden values can't be compared, so
-- anything unreadable is treated as "no information".
local function readable(v)
  return v ~= nil and not (issecretvalue and issecretvalue(v))
end

local function number(v)
  return readable(v) and type(v) == "number" and v or nil
end

-- Runs fn after this many seconds of actual play. One long timer isn't enough: with many addons the
-- loading screen can take longer than the timer, which then fires on the very first frame.
function ns.AfterLoading(seconds, fn)
  if seconds <= 0 then return fn() end
  C_Timer.After(1, function() ns.AfterLoading(seconds - 1, fn) end)
end

local loaded = false -- true once bags and cooldowns can be read

-- Characters ------------------------------------------------------------------
local function setupDB()
  TransmuteReminderDB = TransmuteReminderDB or {}
  db = TransmuteReminderDB
  db.chars = db.chars or {}
  db.reminded = db.reminded or {}
  db.settings = db.settings or {}
  for k, v in pairs(ns.DefaultSettings) do if db.settings[k] == nil then db.settings[k] = v end end
end

local function setupCharacter()
  -- WoW Forever has no realms, and two of your characters can share a first name, so characters are
  -- told apart by their ID. UnitName's second value is the surname here.
  local name, surname = UnitName("player")
  local guid = UnitGUID("player")
  myKey = readable(guid) and guid or name .. " " .. (surname or "") .. " " .. select(2, UnitClass("player"))
  me = db.chars[myKey] or {}
  db.chars[myKey] = me
  me.name = surname and surname ~= "" and name .. " " .. surname or name
  me.class = select(2, UnitClass("player"))
  me.byID = true
  for _, field in ipairs({ "known", "cds", "items", "show", "pick" }) do me[field] = me[field] or {} end
end

-- Learned recipes -------------------------------------------------------------
-- Version 0.1.0 saved characters by first name, so two with the same name shared one record. Each
-- character takes its own crafts back out of that record as it finds them.
local function reclaim(spell)
  local group = Crafts[spell].group
  for key, old in pairs(db.chars) do
    if not old.byID and old.known and old.known[spell] then
      old.known[spell] = nil
      for _, field in ipairs({ "cds", "show", "pick" }) do
        if old[field] and me[field][group] == nil then me[field][group] = old[field][group] end
      end
      if not next(old.known) then db.chars[key] = nil end
    end
  end
end

local function learn(spell)
  if not me or not Crafts[spell] or me.known[spell] then return false end
  me.known[spell] = true
  reclaim(spell)
  return true
end

local function spellKnown(spell)
  local checks = { IsPlayerSpell, IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellKnown }
  for i = 1, 3 do
    if checks[i] then
      local ok, known = pcall(checks[i], spell)
      if ok and readable(known) and known then return true end
    end
  end
  return false
end

-- True or false when the game gives the skill rank, nil when it can't be read.
local function hasSkill(line, rank)
  if not (C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID) then return nil end
  local ok, info = pcall(C_SkillInfo.GetSkillLineInfoByID, line)
  if not ok then return nil end
  return (type(info) == "table" and number(info.rank) or 0) >= rank
end

local itemCount -- defined with the bag code below

local function ownsTool(craft)
  local skilled = hasSkill(craft.skill[1], craft.skill[2])
  if skilled == false then return false end
  if (itemCount(craft.use) or 0) > 0 then return true end
  -- Toys leave the bags and belong to the whole account, so only count them for someone with the skill.
  if skilled and PlayerHasToy then
    local ok, has = pcall(PlayerHasToy, craft.use)
    return ok and readable(has) and has or false
  end
  return false
end

local function hasPerk(perk)
  if not (C_Traits and C_Traits.GetConfigIDByTreeID and C_Traits.GetNodeInfo) then return false end
  local ok, config = pcall(C_Traits.GetConfigIDByTreeID, perk.tree)
  if not ok or not number(config) or config == 0 then return false end
  local ok2, node = pcall(C_Traits.GetNodeInfo, config, perk.node)
  local ranks = ok2 and type(node) == "table" and node.entryIDsWithCommittedRanks
  return type(ranks) == "table" and next(ranks) ~= nil
end

local function has(spell)
  local craft = Crafts[spell]
  if craft.use then return ownsTool(craft) end
  return spellKnown(spell) or craft.perk ~= nil and hasPerk(craft.perk)
end

-- Cooldowns -------------------------------------------------------------------
-- The game clock used for cooldowns wraps at 2^32 ms, which puts the start of a long cooldown in the
-- future after a restart. Step it back when that happens.
local CLOCK_WRAP = 2 ^ 32 / 1000

-- Returns remaining, total; 0 when ready; nil when there is nothing to learn from the answer.
local function remainingFrom(start, duration)
  if not start or not duration then return nil end
  if duration == 0 then return 0 end
  if duration <= 60 then return nil end -- the global cooldown, or a trinket that was just equipped
  local now = GetTime()
  if start > now + 1 then start = start - CLOCK_WRAP end
  local remaining = start + duration - now
  if remaining <= 0 or remaining > duration + 1 then return nil end
  return remaining, duration
end

local function readItemCooldown(item)
  local fn = C_Item and C_Item.GetItemCooldown or C_Container and C_Container.GetItemCooldown
  if not fn then return nil end
  local ok, start, duration = pcall(fn, item)
  if not ok then return nil end
  return remainingFrom(number(start), number(duration))
end

local function readSpellCooldown(spell)
  local start, duration
  if C_Spell and C_Spell.GetSpellCooldown then
    local ok, info = pcall(C_Spell.GetSpellCooldown, spell)
    if not ok or type(info) ~= "table" then return nil end
    start, duration = number(info.startTime), number(info.duration)
  elseif GetSpellCooldown then
    local ok, s, d = pcall(GetSpellCooldown, spell)
    if not ok then return nil end
    start, duration = number(s), number(d)
  end
  return remainingFrom(start, duration)
end

-- A tool's timer can sit on the item or on the spell it casts, so take whichever is running.
function ns.ReadCooldown(spell)
  local remaining, duration = readSpellCooldown(spell)
  local item = Crafts[spell].use
  if item and not (remaining and remaining > 0) then
    local left, total = readItemCooldown(item)
    if left then return left, total end
  end
  return remaining, duration
end

local function setCooldown(group, remaining, duration)
  local cd = me.cds[group] or {}
  me.cds[group] = cd
  local expires = GetServerTime() + math.floor(remaining + 0.5)
  local moved = not cd.expires or math.abs(cd.expires - expires) > 2
  if moved then cd.expires = expires end
  -- The profession window gives time left but no total, so never let the total be too small.
  cd.duration = math.max(duration, remaining)
  return moved
end

-- A saved timer only ends at its own time. After a reload the game answers "no cooldown" until its data
-- has loaded, and that looks the same as "ready", so that answer is never used to end a timer early.
local function scanCooldowns()
  local moved = false
  for group, spells in pairs(Groups) do
    local best, total
    for _, spell in ipairs(spells) do
      if me.known[spell] then
        local remaining, duration = ns.ReadCooldown(spell)
        if remaining and remaining > 0 then
          if not best or remaining > best then best, total = remaining, duration end
        end
      end
    end
    if best then
      moved = setCooldown(group, best, total) or moved
    end
  end
  return moved
end

-- Bags ------------------------------------------------------------------------
function itemCount(item)
  local fn = C_Item and C_Item.GetItemCount or GetItemCount
  if not fn then return nil end
  local ok, n = pcall(fn, item, true) -- true: include the bank, as last seen
  return ok and number(n) or nil
end

local function scanItems()
  local moved = false
  for spell in pairs(me.known) do
    for _, mat in ipairs(Crafts[spell] and Crafts[spell].mats or {}) do
      local n = itemCount(mat[1])
      if n and me.items[mat[1]] ~= n then me.items[mat[1]] = n; moved = true end
    end
  end
  return moved
end

-- Full pass -------------------------------------------------------------------
function ns.Scan()
  if not me or not loaded then return end
  local moved = false
  for spell in pairs(Crafts) do
    if not me.known[spell] then
      if has(spell) then moved = learn(spell) or moved end
    elseif Crafts[spell].use and not has(spell) then
      -- The tool was sold or stored. Keep its card while the timer runs.
      local cd = me.cds[Crafts[spell].group]
      if not cd or cd.expires <= GetServerTime() then me.known[spell] = nil; moved = true end
    end
  end
  moved = scanCooldowns() or moved
  moved = scanItems() or moved
  if moved then changed() end
end

local queued
local function scanSoon(delay)
  if queued then return end
  queued = true
  C_Timer.After(delay or 1, function() queued = nil; ns.Scan() end)
end

-- Profession window -----------------------------------------------------------
-- A second source for what is learned and how long is left. Both window APIs are handled.
local function someoneElsesWindow()
  local TS = C_TradeSkillUI or {}
  for _, fn in pairs({ IsTradeSkillLinked or false, TS.IsTradeSkillLinked or false, TS.IsTradeSkillGuild or false, TS.IsNPCCrafting or false }) do
    if fn then
      local ok, yes = pcall(fn)
      if ok and yes then return true end
    end
  end
  return false
end

local function noteWindowCooldown(spell, remaining)
  remaining = number(remaining)
  if remaining and remaining > 60 then
    return setCooldown(Crafts[spell].group, remaining, Crafts[spell].cd)
  end
end

local function scanWindow()
  if not me or someoneElsesWindow() then return end
  local TS, moved, found = C_TradeSkillUI, false, false
  if TS and TS.GetAllRecipeIDs and TS.GetRecipeInfo then
    local ok, ids = pcall(TS.GetAllRecipeIDs)
    for _, id in ipairs(ok and ids or {}) do
      found = true
      if Crafts[id] then
        local ok2, info = pcall(TS.GetRecipeInfo, id)
        if ok2 and info and info.learned then
          moved = learn(id) or moved
          if TS.GetRecipeCooldown then
            local ok3, left = pcall(TS.GetRecipeCooldown, id)
            if ok3 then moved = noteWindowCooldown(id, left) or moved end
          end
        elseif ok2 and info and info.learned == false and me.known[id] and not spellKnown(id) then
          me.known[id] = nil -- the profession was dropped
          moved = true
        end
      end
    end
  end
  if not found and GetNumTradeSkills and GetTradeSkillInfo then
    local byName = {}
    for spell, craft in pairs(Crafts) do
      -- Tools share their name with the recipe that makes them, which is not what is tracked.
      local name = not craft.use and not craft.perk and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell)
      if name then byName[name] = spell end
    end
    for i = 1, GetNumTradeSkills() or 0 do
      local name, kind = GetTradeSkillInfo(i)
      if name and kind ~= "header" and kind ~= "subheader" then
        local link = GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
        local spell = link and tonumber(link:match("enchant:(%d+)")) or byName[name]
        if spell and Crafts[spell] then
          moved = learn(spell) or moved
          if GetTradeSkillCooldown then moved = noteWindowCooldown(spell, GetTradeSkillCooldown(i)) or moved end
        end
      end
    end
  end
  if moved then changed() end
  scanSoon(0.5)
end

-- What the UI and the reminder read -------------------------------------------
function ns.CraftName(spell)
  local craft = Crafts[spell]
  return craft.name
end

function ns.CraftIcon(spell)
  local item = Crafts[spell].item
  local icon = item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item)
  return icon or (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell)) or 134400
end

-- Tools and perks are used, everything else is crafted.
function ns.Verb(craft) return (craft.use or craft.perk) and "use" or "craft" end

function ns.KnownIn(char, group)
  local list = {}
  for _, spell in ipairs(Groups[group]) do if char.known[spell] then list[#list + 1] = spell end end
  return list
end

local function pickSpell(char, group)
  local pick = char.pick[group]
  if pick and char.known[pick] then return pick end
  return ns.KnownIn(char, group)[1]
end

function ns.IsShown(char, group)
  local show = char.show[group]
  if show ~= nil then return show end
  local spell = pickSpell(char, group)
  return spell ~= nil and Crafts[spell].cd >= ns.SHOW_BY_DEFAULT
end

function ns.SetShown(charKey, group, on)
  db.chars[charKey].show[group] = on and true or false
  changed()
end

-- Shows the next transmute this character knows on the card.
function ns.CyclePick(charKey, group)
  local char = db.chars[charKey]
  local known, current = ns.KnownIn(char, group), pickSpell(char, group)
  if #known < 2 then return end
  for i, spell in ipairs(known) do
    if spell == current then char.pick[group] = known[i % #known + 1]; break end
  end
  changed()
end

-- One entry per character and cooldown. Ready first, then whichever is ready soonest.
function ns.Entries(includeHidden)
  local list, now = {}, GetServerTime()
  for charKey, char in pairs(db.chars) do
    for group in pairs(Groups) do
      local spell = pickSpell(char, group)
      if spell and (includeHidden or ns.IsShown(char, group)) then
        local cd = char.cds[group]
        local left = cd and cd.expires and math.max(0, cd.expires - now) or 0
        local craft = Crafts[spell]
        local mats, enough = {}, true
        for _, mat in ipairs(craft.mats) do
          local have = char.items[mat[1]] or 0
          if have < mat[2] then enough = false end
          mats[#mats + 1] = { item = mat[1], need = mat[2], have = have }
        end
        list[#list + 1] = {
          key = charKey .. "|" .. group, charKey = charKey, char = char, group = group, spell = spell,
          craft = craft, left = left, ready = left <= 0,
          duration = math.max(cd and cd.duration or craft.cd, left, 1), mats = mats, enough = enough,
        }
      end
    end
  end
  table.sort(list, function(a, b)
    if a.left ~= b.left then return a.left < b.left end
    return a.key < b.key
  end)
  return list
end

function ns.TimeText(s)
  s = math.max(0, math.floor(s))
  if s >= 86400 then return ("%dd %dh"):format(s / 86400, s % 86400 / 3600) end
  if s >= 3600 then return ("%dh %02dm"):format(s / 3600, s % 3600 / 60) end
  if s >= 60 then return ("%dm %02ds"):format(s / 60, s % 60) end
  return s .. "s"
end

-- Events ----------------------------------------------------------------------
local events = CreateFrame("Frame")
ns.events = events

local handlers = {}
function handlers.ADDON_LOADED(name)
  if name ~= ADDON then return end
  events:UnregisterEvent("ADDON_LOADED")
  setupDB()
end
function handlers.PLAYER_LOGIN()
  setupCharacter()
  if ns.CreateUI then ns.CreateUI() end
  ns.AfterLoading(5, function() loaded = true; ns.Scan() end)
  if ns.StartReminders then ns.StartReminders() end
end
function handlers.PLAYER_ENTERING_WORLD()
  scanSoon(3)
end
function handlers.SPELL_UPDATE_COOLDOWN() scanSoon(2) end
function handlers.PLAYER_REGEN_ENABLED() scanSoon(1) end
function handlers.BAG_UPDATE_DELAYED() scanSoon(1) end
function handlers.BAG_UPDATE_COOLDOWN() scanSoon(1) end
function handlers.SPELLS_CHANGED() scanSoon(2) end
function handlers.TRADE_SKILL_SHOW() C_Timer.After(0.5, scanWindow) end

local windowQueued
function handlers.TRADE_SKILL_LIST_UPDATE()
  if windowQueued then return end
  windowQueued = true
  C_Timer.After(1, function() windowQueued = nil; scanWindow() end)
end
handlers.TRADE_SKILL_UPDATE = handlers.TRADE_SKILL_LIST_UPDATE

-- A finished craft starts the timer at once; the next scan replaces the guess with the game's time.
function handlers.UNIT_SPELLCAST_SUCCEEDED(_, _, spell)
  if not me or not number(spell) or not Crafts[spell] then return end
  learn(spell)
  local craft = Crafts[spell]
  me.pick[craft.group] = spell
  setCooldown(craft.group, craft.cd, craft.cd)
  changed()
  scanSoon(2)
end

events:SetScript("OnEvent", function(_, event, ...)
  if event ~= "ADDON_LOADED" and not db then return end
  handlers[event](...)
end)
for event in pairs(handlers) do
  -- pcall: an event this client doesn't have raises an error when registered.
  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    pcall(events.RegisterUnitEvent, events, event, "player")
  else
    pcall(events.RegisterEvent, events, event)
  end
end
