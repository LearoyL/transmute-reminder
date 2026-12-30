-- The look: textures, colours, fonts and the small building blocks made from them.
-- Sizes and colours follow the art team's LAYOUT.md. Textures are drawn at twice their display size.
local ADDON, ns = ...

local MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
local Theme = {}
ns.Theme = Theme

local function hex(s)
  return { tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255 }
end

local DEFAULTS = {
  ready = hex("FFD98A"), title = hex("ECDCB4"), readyName = hex("FFF1CF"), brass = hex("D9B56D"),
  ring = hex("8FB4E6"), time = hex("B9D0F0"), name = hex("D8D6D0"), soft = hex("969CAE"), rim = hex("5D6780"),
  enough = hex("7DDC7A"), short = hex("FF7468"), button = hex("B9A77E"), badge = hex("221705"),
}
-- Everything holds on to these colour tables, so a theme change rewrites them in place.
Theme.Colors = {}
for key, c in pairs(DEFAULTS) do Theme.Colors[key] = { c[1], c[2], c[3] } end
local C = Theme.Colors
Theme.TipColors = DEFAULTS

local current = { files = {}, colors = {} }
local repaint = {} -- one function per themed piece, run again when the theme changes
local function themed(fn) repaint[#repaint + 1] = fn; fn() end

Theme.Fonts = {
  display = MEDIA .. "Fonts\\Marcellus-Regular.ttf",
  strong = MEDIA .. "Fonts\\BarlowSemiCondensed-SemiBold.ttf",
  body = MEDIA .. "Fonts\\BarlowSemiCondensed-Medium.ttf",
}

-- A theme only brings the textures it changes. The rest come from the default set.
function Theme.File(name)
  if current.files and current.files[name] then return MEDIA .. "Themes\\" .. current.key .. "\\" .. name .. ".tga" end
  return MEDIA .. name .. ".tga"
end

-- A file added by an update is only loaded after a full game restart, not after /reload.
ns.Themes = ns.Themes or { { key = "Midnight", name = "Midnight Gold" } }

local function find(key)
  for _, theme in ipairs(ns.Themes) do if theme.key == key then return theme end end
  return ns.Themes[1]
end

function Theme.Current() return current end

function Theme.Apply(key)
  current = find(key)
  for name, base in pairs(DEFAULTS) do
    local c = current.colors and current.colors[name] and hex(current.colors[name]) or base
    C[name][1], C[name][2], C[name][3] = c[1], c[2], c[3]
  end
  for _, fn in ipairs(repaint) do fn() end
end

-- The colour that stands for a theme in the menu.
function Theme.Swatch(theme)
  return theme.colors and theme.colors.ready and hex(theme.colors.ready) or DEFAULTS.ready
end

function Theme.Texture(parent, name, layer, color, alpha)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  themed(function()
    if name then t:SetTexture(Theme.File(name)) end
    if color then t:SetVertexColor(color[1], color[2], color[3], alpha or 1) end
  end)
  return t
end

-- Text. The bundled fonts only cover Latin letters, so other scripts use the game's own font.
function Theme.Text(parent, font, size, color)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  local shown = ""
  local function fontPath()
    if shown:find("[\198-\255]") then return STANDARD_TEXT_FONT end
    local file = current.fonts and current.fonts[font]
    return file and MEDIA .. "Fonts\\" .. file or Theme.Fonts[font]
  end
  local function use(path)
    if fs.path == path then return end
    fs:SetFont(path, size, "")
    if not fs:GetFont() then fs:SetFont(STANDARD_TEXT_FONT, size, "") end
    fs.path = path
  end
  themed(function()
    use(fontPath())
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    fs:SetShadowColor(0, 0, 0, current.textShadow == false and 0 or tonumber(current.textShadow) or 1)
  end)
  fs:SetShadowOffset(1, -1)
  fs:SetWordWrap(false)
  function fs:Put(text, c)
    shown = text or ""
    use(fontPath())
    self:SetText(shown)
    if c then self:SetTextColor(c[1], c[2], c[3]) end
  end
  return fs
end

-- Nine-slice background cut by hand, so corners keep their size at any scale.
-- `pixels` is the file size, `margin` the corner in pixels; `out` grows it past the frame's edges.
-- `glow` marks a light effect, which light themes blend differently.
function Theme.Slice(frame, name, pixels, margin, out, glow)
  local corner, uv, set = margin / 2, margin / pixels, { parts = {} }
  out = out or 0
  local cols = { { 0, uv }, { uv, 1 - uv }, { 1 - uv, 1 } }
  local box = CreateFrame("Frame", nil, frame)
  box:SetPoint("TOPLEFT", -out, out)
  box:SetPoint("BOTTOMRIGHT", out, -out)
  box:SetFrameLevel(frame:GetFrameLevel())
  for row = 1, 3 do
    for col = 1, 3 do
      local t = box:CreateTexture(nil, "BACKGROUND")
      t:SetTexCoord(cols[col][1], cols[col][2], cols[row][1], cols[row][2])
      if glow then themed(function() t:SetBlendMode(current.glowBlend or "ADD") end) end
      t:SetPoint("LEFT", box, col == 1 and "LEFT" or col == 2 and "LEFT" or "RIGHT", col == 1 and 0 or col == 2 and corner or -corner, 0)
      t:SetPoint("RIGHT", box, col == 1 and "LEFT" or "RIGHT", col == 1 and corner or col == 2 and -corner or 0, 0)
      t:SetPoint("TOP", box, row == 3 and "BOTTOM" or "TOP", 0, row == 1 and 0 or row == 2 and -corner or corner)
      t:SetPoint("BOTTOM", box, row == 1 and "TOP" or "BOTTOM", 0, row == 1 and -corner or row == 2 and corner or 0)
      set.parts[#set.parts + 1] = t
    end
  end
  function set:Use(file)
    self.file = file
    for _, t in ipairs(self.parts) do t:SetTexture(Theme.File(file)) end
  end
  themed(function() set:Use(set.file or name) end)
  set.box = box
  return set
end

-- Slow breathing glow used by everything that is ready.
function Theme.Pulse(region)
  local group = region:CreateAnimationGroup()
  group:SetLooping("BOUNCE")
  local a = group:CreateAnimation("Alpha")
  a:SetFromAlpha(0.35); a:SetToAlpha(0.8); a:SetDuration(1.6); a:SetSmoothing("IN_OUT")
  region:SetAlpha(0.6)
  return group
end

-- White glyph button, 20x20.
function Theme.GlyphButton(parent, name, tip, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(20, 20)
  b.glyph = Theme.Texture(b, name, "ARTWORK", C.button)
  b.glyph:SetAllPoints()
  b:SetScript("OnEnter", function(self)
    self.glyph:SetVertexColor(C.readyName[1], C.readyName[2], C.readyName[3])
    GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(tip); GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function(self)
    self.glyph:SetVertexColor(C.button[1], C.button[2], C.button[3]); GameTooltip:Hide()
  end)
  b:SetScript("OnClick", onClick)
  return b
end

-- Round dial with the item icon and a ring that fills as the cooldown runs.
-- :Set(icon, ready, fraction done)
function Theme.Dial(parent, size)
  local d = CreateFrame("Frame", nil, parent)
  d:SetSize(size, size)
  d.glow = Theme.Texture(d, "DialGlow", "BACKGROUND")
  themed(function() d.glow:SetBlendMode(current.glowBlend or "ADD") end)
  d.glow:SetSize(size * 124 / 64, size * 124 / 64); d.glow:SetPoint("CENTER")
  d.pulse = Theme.Pulse(d.glow)
  d.base = Theme.Texture(d, "Dial", "BORDER"); d.base:SetAllPoints()
  d.icon = d:CreateTexture(nil, "ARTWORK")
  d.icon:SetSize(size * 43 / 64, size * 43 / 64); d.icon:SetPoint("CENTER")
  d.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- trims the square border baked into item icons
  local mask = d:CreateMaskTexture()
  mask:SetTexture(MEDIA .. "DialMask.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetAllPoints(d.icon)
  d.icon:AddMaskTexture(mask)
  d.full = Theme.Texture(d, "DialRing", "OVERLAY", C.ready); d.full:SetAllPoints()
  d.rim = Theme.Texture(d, "DialRim", "OVERLAY", C.rim); d.rim:SetAllPoints()

  local cd = CreateFrame("Cooldown", nil, d, "CooldownFrameTemplate")
  cd:SetAllPoints()
  cd.noCooldownCount = true -- keeps tullaCTC and similar addons from printing numbers here
  cd:SetHideCountdownNumbers(true)
  cd:SetDrawEdge(false); cd:SetDrawBling(false); cd:SetReverse(true)
  themed(function()
    cd:SetSwipeTexture(Theme.File("DialRing"))
    cd:SetSwipeColor(C.ring[1], C.ring[2], C.ring[3], 1)
  end)
  cd:EnableMouse(false)
  d.cd = cd

  function d:Set(icon, ready, done)
    self.icon:SetTexture(icon)
    self.icon:SetDesaturation(ready and 0 or 0.5)
    local shade = ready and 1 or 0.65
    self.icon:SetVertexColor(shade, shade, shade)
    self.full:SetShown(ready); self.glow:SetShown(ready); self.cd:SetShown(not ready)
    local rim = ready and C.ready or C.rim
    self.rim:SetVertexColor(rim[1], rim[2], rim[3])
    if ready then
      if not self.pulse:IsPlaying() then self.pulse:Play() end
    else
      self.pulse:Stop()
      -- Days-long cooldowns move too slowly to animate: show the fraction as a frozen 100 second timer.
      self.cd:SetCooldown(GetTime() - math.min(math.max(done, 0), 0.999) * 100, 100)
      if self.cd.Pause then self.cd:Pause() end
    end
  end
  return d
end

function Theme.ClassColor(class, plain)
  local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
  if not c then return C.name end
  local scale = not plain and current.classColorScale or 1 -- light themes darken class colours so they stay readable
  return { c.r * scale, c.g * scale, c.b * scale }
end
