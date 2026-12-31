-- The window (cards, collapsed strip, settings) and the minimap button.
local ADDON, ns = ...
local Theme = ns.Theme
local C = Theme.Colors
local T = Theme.TipColors -- tooltips are always dark, whatever the theme

local WIDTH, CARD_W, CARD_H, CARD_STEP, MAX_CARDS = 340, 312, 76, 90, 6
local root, full, strip, options, escape, minimapButton, grip
local cards, dials, rows = {}, {}, {}
local showOptions, offset = false, 0

local function settings() return ns.DB().settings end

local function entryTooltip(owner, e, hint)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(e.craft.name, T.readyName[1], T.readyName[2], T.readyName[3])
  local cc = Theme.ClassColor(e.char.class, true)
  GameTooltip:AddLine(e.char.name, cc[1], cc[2], cc[3])
  if e.ready then
    GameTooltip:AddLine("Ready to " .. ns.Verb(e.craft), T.ready[1], T.ready[2], T.ready[3])
  else
    GameTooltip:AddLine(("Ready in %s (%s)"):format(ns.TimeText(e.left), date("%a %H:%M", time() + e.left)), T.time[1], T.time[2], T.time[3])
  end
  for _, m in ipairs(e.mats) do
    local color = m.have >= m.need and T.enough or T.short
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(m.item) or "Item " .. m.item
    GameTooltip:AddDoubleLine(name, m.have .. "/" .. m.need, 1, 1, 1, color[1], color[2], color[3])
  end
  if e.craft.note then GameTooltip:AddLine(e.craft.note, T.soft[1], T.soft[2], T.soft[3]) end
  if e.charKey ~= ns.MyKey() then GameTooltip:AddLine("Materials as last seen on this character.", T.soft[1], T.soft[2], T.soft[3]) end
  if hint then GameTooltip:AddLine(hint, T.soft[1], T.soft[2], T.soft[3]) end
  GameTooltip:Show()
end

-- Dragging works from anywhere on the window, including its cards.
local function draggable(frame)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function() root:StartMoving() end)
  frame:SetScript("OnDragStop", function()
    root:StopMovingOrSizing()
    settings().left, settings().top = root:GetLeft(), root:GetTop()
    ns.PlaceWindow()
  end)
end

-- Dragging the bottom corner scales the whole window, so the art and text keep their proportions.
local MIN_SCALE, MAX_SCALE = 0.6, 2

local function setScale(scale)
  scale = math.max(MIN_SCALE, math.min(MAX_SCALE, scale))
  local s, old = settings(), root:GetScale()
  -- Positions are measured in the window's own scale. Convert them so the top left corner stays put.
  s.left, s.top = root:GetLeft() * old / scale, root:GetTop() * old / scale
  s.scale = scale
  root:SetScale(scale)
  ns.PlaceWindow()
end

local function createGrip()
  grip = CreateFrame("Button", nil, root)
  grip:SetSize(14, 14)
  grip:SetFrameLevel(root:GetFrameLevel() + 20)
  grip.glyph = Theme.Texture(grip, "BtnGrip", "OVERLAY", C.button)
  grip.glyph:SetAllPoints()
  grip:RegisterForClicks("RightButtonUp")
  local function pull()
    local x, y = GetCursorPosition()
    local ui = UIParent:GetEffectiveScale()
    local eff = root:GetEffectiveScale()
    local wide = (x - root:GetLeft() * eff) / (root:GetWidth() * ui)
    local tall = (root:GetTop() * eff - y) / (root:GetHeight() * ui)
    return math.max(wide, tall)
  end
  grip:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    local slack = root:GetScale() - pull() -- keeps the window from jumping when grabbed
    self:SetScript("OnUpdate", function() setScale(pull() + slack) end)
  end)
  local function stop(self) self:SetScript("OnUpdate", nil) end
  grip:SetScript("OnMouseUp", stop)
  grip:SetScript("OnHide", stop)
  grip:SetScript("OnClick", function() setScale(1) end)
  grip:SetScript("OnEnter", function(self)
    self.glyph:SetVertexColor(C.readyName[1], C.readyName[2], C.readyName[3])
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Drag to resize"); GameTooltip:AddLine("Right-click for normal size.", T.soft[1], T.soft[2], T.soft[3])
    GameTooltip:Show()
  end)
  grip:SetScript("OnLeave", function(self)
    self.glyph:SetVertexColor(C.button[1], C.button[2], C.button[3]); GameTooltip:Hide()
  end)
end

-- Cards -----------------------------------------------------------------------
local function createCard(i)
  local card = CreateFrame("Button", nil, full)
  card:SetSize(CARD_W, CARD_H)
  card:SetPoint("TOPLEFT", 14, -64 - (i - 1) * CARD_STEP)
  card:RegisterForClicks("RightButtonUp")
  draggable(card)

  card.glow = CreateFrame("Frame", nil, card)
  card.glow:SetAllPoints()
  Theme.Slice(card.glow, "CardGlow", 256, 88, 20, true)
  card.pulse = Theme.Pulse(card.glow)

  local body = CreateFrame("Frame", nil, card)
  body:SetAllPoints()
  body:SetFrameLevel(card:GetFrameLevel() + 3)
  card.back = Theme.Slice(body, "Card", 128, 36)
  local face = CreateFrame("Frame", nil, body)
  face:SetAllPoints()
  face:SetFrameLevel(body:GetFrameLevel() + 2)

  card.dial = Theme.Dial(face, 64)
  card.dial:SetPoint("TOPLEFT", 8, -6)
  card.time = Theme.Text(face, "strong", 20)
  card.time:SetPoint("TOPRIGHT", -14, -8)
  card.sub = Theme.Text(face, "body", 13, C.soft)
  card.sub:SetPoint("TOPRIGHT", -14, -33)
  card.name = Theme.Text(face, "display", 18)
  card.name:SetPoint("TOPLEFT", 84, -7)
  card.name:SetPoint("RIGHT", card.time, "LEFT", -8, 0)
  card.name:SetJustifyH("LEFT")
  card.who = Theme.Text(face, "body", 13)
  card.who:SetPoint("TOPLEFT", 84, -30)
  card.who:SetPoint("RIGHT", card.sub, "LEFT", -8, 0)
  card.who:SetJustifyH("LEFT")

  card.mats = {}
  for n = 1, 2 do
    local m = { icon = face:CreateTexture(nil, "ARTWORK") }
    m.icon:SetSize(16, 16)
    m.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    if n == 1 then m.icon:SetPoint("TOPLEFT", 84, -52)
    else m.icon:SetPoint("LEFT", card.mats[n - 1].text, "RIGHT", 12, 0) end
    m.frame = Theme.Texture(face, "MatFrame", "OVERLAY")
    m.frame:SetAllPoints(m.icon)
    m.text = Theme.Text(face, "body", 13)
    m.text:SetPoint("LEFT", m.icon, "RIGHT", 5, 0)
    card.mats[n] = m
  end

  card:SetScript("OnEnter", function(self)
    local others = #ns.KnownIn(self.entry.char, self.entry.group) > 1
    entryTooltip(self, self.entry, others and "Right-click to show another transmute on this cooldown." or nil)
  end)
  card:SetScript("OnLeave", function() GameTooltip:Hide() end)
  card:SetScript("OnClick", function(self)
    ns.CyclePick(self.entry.charKey, self.entry.group)
    if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
  end)

  function card:Fill(e)
    self.entry = e
    self.dial:Set(ns.CraftIcon(e.spell), e.ready, 1 - e.left / e.duration)
    self.name:Put(e.craft.name, e.ready and C.readyName or C.name)
    self.who:Put(e.char.name, Theme.ClassColor(e.char.class))
    self.back:Use(e.ready and "CardReady" or "Card")
    self.glow:SetShown(e.ready)
    if e.ready then
      if not self.pulse:IsPlaying() then self.pulse:Play() end
      self.time:Put("READY", C.ready)
      self.sub:Put(e.enough and ns.Verb(e.craft) .. " it now" or "needs materials", e.enough and C.soft or C.short)
    else
      self.pulse:Stop()
      self.time:Put(ns.TimeText(e.left), C.time)
      self.sub:Put("ready " .. date("%a %H:%M", time() + e.left), C.soft)
    end
    for n, m in ipairs(self.mats) do
      local mat = e.mats[n]
      m.icon:SetShown(mat ~= nil); m.frame:SetShown(mat ~= nil); m.text:SetShown(mat ~= nil)
      if mat then
        local color = mat.have >= mat.need and C.enough or C.short
        m.icon:SetTexture(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(mat.item) or 134400)
        m.frame:SetVertexColor(color[1], color[2], color[3])
        m.text:Put(mat.have .. "/" .. mat.need, color)
      end
    end
  end
  return card
end

local function createStripDial(i)
  local b = CreateFrame("Button", nil, strip)
  b:SetSize(52, 52)
  b:SetPoint("TOPLEFT", 18 + (i - 1) * 64, -16)
  draggable(b)
  b.dial = Theme.Dial(b, 52)
  b.dial:SetPoint("CENTER")
  b:SetScript("OnEnter", function(self) entryTooltip(self, self.entry, "Click to expand.") end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:SetScript("OnClick", function() ns.SetCompact(false) end)
  return b
end

-- Settings --------------------------------------------------------------------
local TOGGLES = {
  { "daily", "Remind me every day until it is crafted" },
  { "alert", "Alert me the moment a craft is ready" },
  { "sound", "Play a sound" },
  { "minimap", "Show the minimap button" },
}

-- Drop-down list of themes under the Theme row. Clicking anywhere else closes it.
local themeMenu
local function openThemeMenu(row)
  local m = themeMenu
  if not m then
    m = CreateFrame("Frame", nil, options)
    themeMenu = m
    m:Hide()
    m:SetFrameStrata("DIALOG")
    m:SetFrameLevel(20)
    m:SetSize(170, #ns.Themes * 24 + 16)
    m:EnableMouse(true)
    m:SetScript("OnHide", function(self) self:Hide() end) -- stay closed when settings reopen
    local outside = CreateFrame("Button", nil, m)
    outside:SetFrameLevel(10)
    outside:SetAllPoints(UIParent)
    outside:RegisterForClicks("LeftButtonDown", "RightButtonDown")
    outside:SetScript("OnClick", function() m:Hide() end)
    -- The card art is slightly see-through, so a solid layer goes behind it.
    m.fill = m:CreateTexture(nil, "BACKGROUND")
    m.fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    m.fill:SetPoint("TOPLEFT", 6, -6); m.fill:SetPoint("BOTTOMRIGHT", -6, 6)
    local back = CreateFrame("Frame", nil, m)
    back:SetAllPoints(); back:SetFrameLevel(22)
    Theme.Slice(back, "Card", 128, 36)
    m.items = {}
    for i, theme in ipairs(ns.Themes) do
      local item = CreateFrame("Button", nil, m)
      item:SetFrameLevel(25)
      item:SetSize(154, 24); item:SetPoint("TOPLEFT", 8, -8 - (i - 1) * 24)
      item.hover = item:CreateTexture(nil, "BACKGROUND")
      item.hover:SetTexture("Interface\\Buttons\\WHITE8X8")
      item.hover:SetAllPoints(); item.hover:Hide()
      local swatch, c = item:CreateTexture(nil, "ARTWORK"), Theme.Swatch(theme)
      swatch:SetTexture("Interface\\Buttons\\WHITE8X8")
      swatch:SetVertexColor(c[1], c[2], c[3])
      swatch:SetSize(10, 10); swatch:SetPoint("LEFT", 8, 0)
      item.label = Theme.Text(item, "body", 13)
      item.label:SetPoint("LEFT", 26, 0)
      item:SetScript("OnEnter", function(self) self.hover:Show() end)
      item:SetScript("OnLeave", function(self) self.hover:Hide() end)
      item:SetScript("OnClick", function() m:Hide(); ns.SetTheme(theme.key) end)
      m.items[i] = item
    end
  end
  if m:IsShown() then m:Hide() return end
  local light = Theme.Current().textShadow == false
  local shade = light and 0.92 or 0.06
  m.fill:SetVertexColor(shade, light and 0.86 or 0.06, light and 0.72 or 0.08, 1)
  for i, theme in ipairs(ns.Themes) do
    local item = m.items[i]
    item.label:Put(theme.name, theme.key == Theme.Current().key and C.ready or C.name)
    item.hover:SetVertexColor(C.brass[1], C.brass[2], C.brass[3], 0.2)
    item.hover:Hide()
  end
  m:ClearAllPoints()
  m:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 4, -2)
  m:Show()
end

local function optionRow(i)
  local row = rows[i]
  if row then return row end
  row = CreateFrame("Button", nil, options)
  row:SetSize(CARD_W - 8, 22)
  row:SetPoint("TOPLEFT", 18, -60 - (i - 1) * 23)
  row.box = Theme.Texture(row, "MatFrame", "ARTWORK", C.brass)
  row.box:SetSize(16, 16); row.box:SetPoint("LEFT")
  row.tick = row:CreateTexture(nil, "OVERLAY")
  row.tick:SetTexture("Interface\\Buttons\\WHITE8X8")
  row.tick:SetSize(8, 8); row.tick:SetPoint("CENTER", row.box)
  row.label = Theme.Text(row, "body", 13)
  row.who = Theme.Text(row, "body", 13)
  row.arrow = Theme.Texture(row, "BtnCollapse", "ARTWORK", C.button)
  row.arrow:SetSize(16, 16); row.arrow:SetPoint("RIGHT"); row.arrow:SetRotation(math.pi)
  row.label:SetPoint("LEFT", 24, 0)
  row.label:SetPoint("RIGHT", row.who, "LEFT", -8, 0)
  row.label:SetJustifyH("LEFT")
  row:SetScript("OnClick", function(self) if self.click then self.click(self) end end)
  row:SetScript("OnEnter", function(self) self.label:SetAlpha(0.8) end)
  row:SetScript("OnLeave", function(self) self.label:SetAlpha(1) end)
  rows[i] = row
  return row
end

local function fillOptions()
  local i = 0
  local function add(label, on, who, whoColor, click, menu)
    i = i + 1
    local row = optionRow(i)
    row.label:Put(label, click and C.name or C.brass)
    row.who:Put(who or "", whoColor)
    row.box:SetShown(on ~= nil); row.tick:SetShown(on == true)
    row.tick:SetVertexColor(C.ready[1], C.ready[2], C.ready[3])
    row.arrow:SetShown(menu == true)
    row.who:SetPoint("RIGHT", menu and -20 or -4, 0)
    row.click = click
    row:Show()
  end
  for _, t in ipairs(TOGGLES) do
    local key = t[1]
    add(t[2], settings()[key], nil, nil, function()
      settings()[key] = not settings()[key]
      ns.Changed()
    end)
  end
  if #ns.Themes > 1 then
    add("Theme", nil, Theme.Current().name, C.ready, openThemeMenu, true)
  end
  local all = ns.Entries(true)
  table.sort(all, function(a, b) return a.key < b.key end)
  add(#all > 0 and "Cooldowns to track" or "No cooldowns found yet")
  for _, e in ipairs(all) do
    local on = ns.IsShown(e.char, e.group)
    add(e.craft.name, on, e.char.name, Theme.ClassColor(e.char.class), function() ns.SetShown(e.charKey, e.group, not on) end)
  end
  for n = i + 1, #rows do rows[n]:Hide() end
  return 60 + i * 23 + 34 -- leaves the last row clear of the resize grip
end

-- Refresh ---------------------------------------------------------------------
function ns.Refresh()
  if not root then return end
  local entries, ready = ns.Entries(), 0
  for _, e in ipairs(entries) do if e.ready then ready = ready + 1 end end

  minimapButton:SetShown(settings().minimap)
  minimapButton.badge:SetShown(ready > 0)
  minimapButton.count:Put(ready > 0 and tostring(ready) or "", C.badge)

  if not root:IsShown() then return end
  -- An empty strip would have nothing to click, so an empty list always shows the full window.
  local compact = settings().compact and #entries > 0 and not showOptions
  full:SetShown(not compact); strip:SetShown(compact)
  escape:SetShown(not compact)
  -- The strip has no free corner, so there the grip only appears while the mouse is over it.
  local inset = compact and 8 or 20
  grip:SetPoint("BOTTOMRIGHT", -inset, inset)
  if not compact then grip:SetAlpha(1) end
  if compact then
    for i, e in ipairs(entries) do
      dials[i] = dials[i] or createStripDial(i)
      dials[i].entry = e
      dials[i].dial:Set(ns.CraftIcon(e.spell), e.ready, 1 - e.left / e.duration)
      dials[i]:Show()
    end
    for i = #entries + 1, #dials do dials[i]:Hide() end
    root:SetSize(88 + 64 * (#entries - 1), 84)
    return
  end

  options:SetShown(showOptions)
  full.title:Put(showOptions and "Settings" or "Transmutes", C.title)
  full.empty:SetShown(#entries == 0 and not showOptions)
  offset = math.max(0, math.min(offset, #entries - MAX_CARDS))
  local shown = showOptions and 0 or math.min(#entries, MAX_CARDS)
  for i = 1, shown do
    cards[i] = cards[i] or createCard(i)
    cards[i]:Fill(entries[i + offset])
    cards[i]:Show()
  end
  for i = shown + 1, #cards do cards[i]:Hide() end
  local height = showOptions and fillOptions() or 78 + CARD_STEP * math.max(shown, 1) - 14
  root:SetSize(WIDTH, height)
end

function ns.PlaceWindow()
  root:ClearAllPoints()
  local s = settings()
  if s.left and s.top then root:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", s.left, s.top)
  else root:SetPoint("TOPLEFT", UIParent, "CENTER", 260, 160) end
end

function ns.SetWindowShown(on)
  settings().closed = not on
  if on then
    root:Show(); ns.Refresh()
  else
    showOptions = false
    root:Hide(); escape:Hide()
  end
end
function ns.ToggleWindow() ns.SetWindowShown(not root:IsShown()) end
function ns.SetCompact(on) settings().compact = on; GameTooltip:Hide(); ns.Refresh() end

function ns.SetTheme(key)
  settings().theme = key
  Theme.Apply(key)
  ns.Changed()
end

-- Minimap button --------------------------------------------------------------
local function placeMinimapButton()
  local angle = math.rad(settings().minimapAngle)
  local radius = Minimap:GetWidth() / 2 + 8
  minimapButton:ClearAllPoints()
  minimapButton:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function createMinimapButton()
  local b = CreateFrame("Button", "TransmuteReminderMinimapButton", Minimap)
  minimapButton = b
  b:SetSize(32, 32)
  b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
  b.icon = Theme.Texture(b, "Icon", "ARTWORK"); b.icon:SetAllPoints()
  b.badge = Theme.Texture(b, "Badge", "OVERLAY")
  b.badge:SetSize(18, 18); b.badge:SetPoint("CENTER", b, "TOPRIGHT")
  b.count = Theme.Text(b, "strong", 12, C.badge)
  b.count:SetShadowOffset(0, 0)
  b.count:SetDrawLayer("OVERLAY", 7)
  b.count:SetPoint("CENTER", b.badge)
  b:RegisterForClicks("LeftButtonUp")
  b:RegisterForDrag("LeftButton")
  b:SetScript("OnClick", ns.ToggleWindow)
  b:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
      local x, y = GetCursorPosition()
      local scale, cx, cy = Minimap:GetEffectiveScale(), Minimap:GetCenter()
      settings().minimapAngle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
      placeMinimapButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  b:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Transmute Reminder", T.readyName[1], T.readyName[2], T.readyName[3])
    for _, e in ipairs(ns.Entries()) do
      local cc, tc = Theme.ClassColor(e.char.class, true), e.ready and T.ready or T.time
      GameTooltip:AddDoubleLine(("%s, %s"):format(e.craft.name, e.char.name), e.ready and "READY" or ns.TimeText(e.left),
        cc[1], cc[2], cc[3], tc[1], tc[2], tc[3])
    end
    GameTooltip:AddLine("Click to open or close. Drag to move.", T.soft[1], T.soft[2], T.soft[3])
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  placeMinimapButton()
end

-- Setup -----------------------------------------------------------------------
function ns.CreateUI()
  root = CreateFrame("Frame", "TransmuteReminderFrame", UIParent)
  root:SetSize(WIDTH, 154)
  root:SetFrameStrata("MEDIUM"); root:SetToplevel(true)
  root:SetMovable(true); root:SetClampedToScreen(true)
  draggable(root)
  Theme.Slice(root, "Panel", 256, 72)

  full = CreateFrame("Frame", nil, root); full:SetAllPoints()
  full:SetFrameLevel(root:GetFrameLevel() + 2)
  strip = CreateFrame("Frame", nil, root); strip:SetAllPoints()
  strip:SetFrameLevel(root:GetFrameLevel() + 2)
  strip:SetScript("OnUpdate", function() grip:SetAlpha(root:IsMouseOver() and 1 or 0) end)

  local clip = CreateFrame("Frame", nil, full)
  clip:SetPoint("TOPLEFT", 8, -8); clip:SetPoint("BOTTOMRIGHT", -8, 8)
  clip:SetClipsChildren(true)
  local rune = Theme.Texture(clip, "RuneCircle", "BACKGROUND", C.brass, 0.09)
  rune:SetSize(300, 300); rune:SetPoint("TOPLEFT", 82, -4)

  local icon = Theme.Texture(full, "Icon"); icon:SetSize(28, 28); icon:SetPoint("TOPLEFT", 16, -12)
  full.title = Theme.Text(full, "display", 18, C.title); full.title:SetPoint("TOPLEFT", 52, -15)
  local line = Theme.Texture(full, "Divider"); line:SetSize(256, 8); line:SetPoint("TOPLEFT", 42, -46)
  local gear = Theme.GlyphButton(full, "BtnSettings", "Settings", function() showOptions = not showOptions; ns.Refresh() end)
  gear:SetPoint("TOPLEFT", 254, -15)
  local fold = Theme.GlyphButton(full, "BtnCollapse", "Shrink to dials", function() showOptions = false; ns.SetCompact(true) end)
  fold:SetPoint("TOPLEFT", 278, -15)
  local close = Theme.GlyphButton(full, "BtnClose", "Close", function() ns.SetWindowShown(false) end)
  close:SetPoint("TOPLEFT", 302, -15)

  full.empty = Theme.Text(full, "body", 13, C.soft)
  full.empty:SetWordWrap(true)
  full.empty:SetWidth(280); full.empty:SetPoint("TOP", 0, -78)
  full.empty:SetText("No crafts to show yet. Log in to each character once and open its Alchemy or Tailoring window, and they appear here.")

  options = CreateFrame("Frame", nil, full); options:SetAllPoints()

  root:EnableMouseWheel(true)
  root:SetScript("OnMouseWheel", function(_, delta) offset = offset - delta; ns.Refresh() end)

  -- Escape closes the full window but leaves the small strip alone.
  escape = CreateFrame("Frame", "TransmuteReminderEscape", UIParent)
  escape:Hide()
  escape:SetScript("OnHide", function(self)
    if not self:IsShown() and root:IsShown() and full:IsShown() then ns.SetWindowShown(false) end
  end)
  table.insert(UISpecialFrames, "TransmuteReminderEscape")

  createGrip()
  root:SetScale(settings().scale or 1)
  createMinimapButton()
  Theme.Apply(settings().theme)
  ns.PlaceWindow()
  root:SetShown(not settings().closed)
  ns.OnChange(ns.Refresh)
  C_Timer.NewTicker(1, ns.Refresh)
  ns.Refresh()
end

function TransmuteReminder_OnCompartmentClick() ns.ToggleWindow() end
