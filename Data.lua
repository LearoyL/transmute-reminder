-- Every craft the addon knows about.
-- `cd` is only the starting guess in seconds: the time the game reports always wins.
-- Crafts in the same group share one cooldown, so they share one card.
local _, ns = ...

local H = 3600

ns.Crafts = {
  -- Alchemy, shared transmute cooldown. `order` decides which one a card shows first.
  [17187]   = { group = "transmute", order = 1,  cd = 47 * H, item = 12360,  name = "Arcanite Bar",     mats = { { 12359, 1 }, { 12363, 1 } } },
  [1317279] = { group = "transmute", order = 2,  cd = 47 * H, item = 251290, name = "Legionite Bar",    mats = { { 248819, 1 }, { 251291, 1 } } },
  [17566]   = { group = "transmute", order = 3,  cd = 23 * H, item = 12803,  name = "Earth to Life",    mats = { { 7076, 1 } } },
  [17561]   = { group = "transmute", order = 4,  cd = 23 * H, item = 7080,   name = "Earth to Water",   mats = { { 7076, 1 } } },
  [17562]   = { group = "transmute", order = 5,  cd = 23 * H, item = 7082,   name = "Water to Air",     mats = { { 7080, 1 } } },
  [17559]   = { group = "transmute", order = 6,  cd = 23 * H, item = 7078,   name = "Air to Fire",      mats = { { 7082, 1 } } },
  [17560]   = { group = "transmute", order = 7,  cd = 23 * H, item = 7076,   name = "Fire to Earth",    mats = { { 7078, 1 } } },
  [17563]   = { group = "transmute", order = 8,  cd = 23 * H, item = 7080,   name = "Undeath to Water", mats = { { 12808, 1 } } },
  [17564]   = { group = "transmute", order = 9,  cd = 23 * H, item = 12808,  name = "Water to Undeath", mats = { { 7080, 1 } } },
  [17565]   = { group = "transmute", order = 10, cd = 23 * H, item = 7076,   name = "Life to Earth",    mats = { { 12803, 1 } } },
  [22430]   = { group = "transmute", order = 11, cd = 2 * H,  item = 17967,  name = "Refined Scale of Onyxia", mats = { { 15410, 1 } } },
  [25146]   = { group = "transmute", order = 12, cd = 600,    item = 7068,   name = "Elemental Fire",   mats = { { 7077, 1 } } },

  -- Alchemy, each on its own cooldown.
  [11479]   = { group = "irongold",   order = 1, cd = 1 * H,  item = 3577,   name = "Gold Bar",         mats = { { 3575, 1 } } },
  [11480]   = { group = "truesilver", order = 1, cd = 1 * H,  item = 6037,   name = "Truesilver Bar",   mats = { { 3860, 1 } } },

  -- Tailoring.
  [18560]   = { group = "mooncloth",  order = 1, cd = 95 * H, item = 14342,  name = "Mooncloth",        mats = { { 14256, 2 } }, note = "Craft it at a Moonwell." },

  -- Tools with a cooldown, keyed by the spell they cast. `use` is the item a character has to own, and
  -- `skill` the profession (skill line, rank) needed to use it.
  [19566]   = { group = "saltshaker", order = 1,  cd = 71 * H, item = 15846, name = "Salt Shaker",      mats = { { 8150, 1 } }, use = 15846, skill = { 165, 250 }, note = "Makes Refined Deeprock Salt." },
  [21935]   = { group = "snowmaster", order = 1,  cd = 23 * H, item = 17716, name = "Snowmaster 9000",  mats = { { 159, 1 } },  use = 17716, skill = { 202, 190 } },
  [11209]   = { group = "signet",     order = 1,  cd = 3 * H,  item = 8703,  name = "Signet of Expertise", mats = {},           use = 8703,  skill = { 164, 185 } },

  -- Legacy perk. `perk` is its place in the Legacy talent tree.
  [1225469] = { group = "study",      order = 1,  cd = 23 * H, name = "Dedicated Study", mats = {}, perk = { tree = 1187, node = 110284 }, note = "Raises your lowest profession." },
}

-- Crafts quicker than this start switched off, so an hourly one never nags you.
ns.SHOW_BY_DEFAULT = 20 * H

ns.Groups = {} -- group -> spell ids, best first
for spell, craft in pairs(ns.Crafts) do
  ns.Groups[craft.group] = ns.Groups[craft.group] or {}
  table.insert(ns.Groups[craft.group], spell)
end
for _, spells in pairs(ns.Groups) do
  table.sort(spells, function(a, b) return ns.Crafts[a].order < ns.Crafts[b].order end)
end
