-- The daily reminder and the ready alert. Both use the same banner.
local ADDON, ns = ...
local Theme = ns.Theme
local C = Theme.Colors

local banner
local queue, cooling = {}, {}
local lastDay

local function today() return date("%Y-%m-%d") end

local function createBanner()
  local b = CreateFrame("Button", nil, UIParent)
  banner = b
  b:SetSize(440, 110)
  b:SetPoint("TOP", UIParent, "TOP", 0, -120)
  b:SetFrameStrata("HIGH")
  b:Hide()
  local back = Theme.Texture(b, "Banner", "BACKGROUND"); back:SetAllPoints()
  local rune = Theme.Texture(b, "RuneCircle", "BORDER", C.ready, 0.35)
  rune:SetSize(100, 100); rune:SetPoint("TOPLEFT", 5, -5)
  local spin = rune:CreateAnimationGroup()
  spin:SetLooping("REPEAT")
  local turn = spin:CreateAnimation("Rotation")
  turn:SetDegrees(-360); turn:SetDuration(40)
  b.dial = Theme.Dial(b, 70); b.dial:SetPoint("TOPLEFT", 20, -20)
  b.kicker = Theme.Text(b, "body", 13, C.ready); b.kicker:SetPoint("TOPLEFT", 122, -22)
  b.name = Theme.Text(b, "display", 25, C.readyName); b.name:SetPoint("TOPLEFT", 122, -36)
  b.who = Theme.Text(b, "body", 13); b.who:SetPoint("TOPLEFT", 122, -69)

  b.name:SetWidth(180); b.name:SetJustifyH("LEFT")
  b.who:SetWidth(180); b.who:SetJustifyH("LEFT")

  local z = CreateFrame("Button", nil, b)
  z:SetSize(100, 28); z:SetPoint("TOPLEFT", 308, -41)
  z:SetFrameLevel(b:GetFrameLevel() + 5)
  Theme.Slice(z, "BtnPill", 64, 20)
  local face = CreateFrame("Frame", nil, z)
  face:SetAllPoints(); face:SetFrameLevel(z:GetFrameLevel() + 2)
  z.glyph = Theme.Texture(face, "BtnSnooze", "ARTWORK", C.ready)
  z.glyph:SetSize(18, 18); z.glyph:SetPoint("LEFT", 8, 0)
  z.label = Theme.Text(face, "body", 13, C.title)
  z.label:SetPoint("LEFT", 31, 0); z.label:Put("Snooze 1h")
  local function tint(glyph, text)
    z.glyph:SetVertexColor(glyph[1], glyph[2], glyph[3]); z.label:SetTextColor(text[1], text[2], text[3])
  end
  z:SetScript("OnEnter", function(self)
    b.show:Pause()
    tint(C.readyName, C.readyName)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText("Remind me again in 1 hour"); GameTooltip:Show()
  end)
  z:SetScript("OnLeave", function()
    tint(C.ready, C.title); GameTooltip:Hide()
    if b:IsShown() then b.show:Play() end
  end)
  z:SetScript("OnClick", function() ns.Snooze() end)
  b.snooze = z

  -- Slides in from the left, holds, then fades.
  local show = b:CreateAnimationGroup()
  local function anim(kind, order, duration, delay)
    local a = show:CreateAnimation(kind)
    a:SetOrder(order); a:SetDuration(duration)
    if delay then a:SetStartDelay(delay) end
    return a
  end
  local jump = anim("Translation", 1, 0.001); jump:SetOffset(-30, 0)
  local slide = anim("Translation", 2, 0.35); slide:SetOffset(30, 0); slide:SetSmoothing("OUT")
  local fadeIn = anim("Alpha", 2, 0.35); fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1)
  local fadeOut = anim("Alpha", 3, 0.6, 8); fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0)
  show:SetScript("OnFinished", function() b:Hide(); ns.NextBanner() end)
  b.show, b.spin = show, spin

  -- The banner waits while the mouse is on it.
  b:SetScript("OnEnter", function(self) self.show:Pause() end)
  b:SetScript("OnLeave", function(self) if self:IsShown() then self.show:Play() end end)
  b:SetScript("OnClick", function(self)
    self.show:Stop(); self:Hide(); wipe(queue)
    ns.SetWindowShown(true)
  end)
end

function ns.NextBanner()
  if banner:IsShown() then return end
  local item = table.remove(queue, 1)
  if not item then return end
  banner.item = item
  local e = item.entry
  banner.dial:Set(ns.CraftIcon(e.spell), true, 1)
  banner.kicker:Put(e.enough and item.kicker or "Ready, needs materials")
  banner.name:Put(e.craft.name)
  -- Shrink a long name to fit beside the snooze button instead of cutting it off.
  if banner.name.SetTextScale and banner.name.GetUnboundedStringWidth then
    banner.name:SetTextScale(1)
    local width = banner.name:GetUnboundedStringWidth()
    if width > 178 then banner.name:SetTextScale(178 / width) end
  end
  banner.who:Put(e.char.name, Theme.ClassColor(e.char.class))
  banner:Show()
  banner.spin:Play()
  banner.show:Play()
  if ns.DB().settings.sound then PlaySound(SOUNDKIT and SOUNDKIT.UI_BNET_TOAST or 18019) end
end

-- Puts off everything on the banner, and any other reminder, for an hour.
function ns.Snooze()
  local db = ns.DB()
  table.insert(queue, 1, banner.item)
  for _, item in ipairs(queue) do
    if not item.test then
      db.reminded[item.entry.key] = nil
      cooling[item.entry.key] = item.justNow
    end
  end
  wipe(queue)
  db.snoozeUntil = GetServerTime() + 3600
  banner.show:Stop(); banner:Hide()
  ns.Print("Snoozed for an hour.")
end

-- Decides what to announce. Each ready craft is announced once a day until it is made, plus once at
-- the moment its cooldown runs out.
function ns.CheckReminders()
  if InCombatLockdown() then return end -- wait until the fight is over
  local db, day = ns.DB(), today()
  if (db.snoozeUntil or 0) > GetServerTime() then return end
  if lastDay ~= day then wipe(cooling); lastDay = day end
  for _, e in ipairs(ns.Entries()) do
    if not e.ready then
      cooling[e.key] = true
      db.reminded[e.key] = nil
    elseif db.reminded[e.key] ~= day then
      local justNow = cooling[e.key]
      local wanted
      if justNow then wanted = db.settings.alert else wanted = db.settings.daily end
      if wanted then
        db.reminded[e.key] = day
        cooling[e.key] = nil
        queue[#queue + 1] = { entry = e, justNow = justNow, kicker = justNow and "Just became ready" or "Ready to " .. ns.Verb(e.craft) }
        ns.Print(("%s is ready on %s%s."):format(e.craft.name, e.char.name, e.enough and "" or ", but it needs materials"))
      end
    end
  end
  ns.NextBanner()
end

-- Once a day, when nothing is ready, say when the next craft is.
local function tellNext()
  local db, first = ns.DB(), ns.Entries()[1]
  if not first or first.ready or not db.settings.daily or db.toldNext == today() then return end
  db.toldNext = today()
  ns.Print(("Nothing to do right now. Next is %s on %s in %s."):format(first.craft.name, first.char.name, ns.TimeText(first.left)))
end

-- Starts after the login scans, so a cooldown that is still loading isn't announced as ready.
function ns.StartReminders()
  createBanner()
  -- Forget reminders for characters that no longer have a record.
  local db = ns.DB()
  for key in pairs(db.reminded) do
    if not db.chars[key:match("^(.*)|")] then db.reminded[key] = nil end
  end
  ns.AfterLoading(20, function()
    ns.CheckReminders()
    tellNext()
    C_Timer.NewTicker(5, ns.CheckReminders)
  end)
end

-- Slash commands --------------------------------------------------------------
SLASH_TRANSMUTEREMINDER1 = "/transmute"
SLASH_TRANSMUTEREMINDER2 = "/tmr"
SlashCmdList.TRANSMUTEREMINDER = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  if msg == "test" then
    local e = ns.Entries()[1]
    if not e then return ns.Print("Nothing is tracked yet. Open your Alchemy or Tailoring window once, or carry your Salt Shaker.") end
    queue[#queue + 1] = { entry = e, test = true, kicker = "Test reminder" }
    ns.NextBanner()
  elseif msg == "debug" then
    ns.Scan()
    for spell, craft in pairs(ns.Crafts) do
      if ns.DB().chars[ns.MyKey()].known[spell] then
        local left, total = ns.ReadCooldown(spell)
        ns.Print(("%s (%d): game says %s of %s"):format(craft.name, spell, left and ns.TimeText(left) or "nothing", total and ns.TimeText(total) or "-"))
      end
    end
  elseif msg == "" then
    ns.ToggleWindow()
  else
    ns.Print("/transmute opens the window. /transmute test previews the reminder. /transmute debug prints the raw cooldowns.")
  end
end
