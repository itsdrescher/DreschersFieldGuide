-- Drescher's Field Guide – Fertigkeiten-Übersicht
-- Alle Waffen, die deine Klasse benutzen kann: aktueller Wert, Maximum, Fortschritt seit dem
-- Einloggen – und für noch nicht gelernte Waffen, bei welchem Waffenmeister es sie gibt.
-- Darunter alle weiteren Fertigkeiten (Verteidigung, Berufe, Kochen, Erste Hilfe …).

local ADDON, ns = ...
local L = ns.L

local WIDTH, ROW_H = 300, 18
local frame
local rows = {}
local baseline = {}      -- [Name] = Wert beim ersten Anzeigen in dieser Sitzung

---------------------------------------------------------------------------
-- Daten
---------------------------------------------------------------------------
-- spell = Waffen-Grundfertigkeit (der Spruch, den man beim Waffenmeister lernt)
-- en/de = mögliche Namen in der Fertigkeitenliste (zusätzlich zum Spruchnamen)
local WEAPONS = {
  { key = "sword1",  spell = 201,   en = { "Swords", "One-Handed Swords" },  de = { "Schwerter", "Einhandschwerter" } },
  { key = "sword2",  spell = 202,   en = { "Two-Handed Swords" },            de = { "Zweihandschwerter" } },
  { key = "axe1",    spell = 196,   en = { "Axes", "One-Handed Axes" },      de = { "Äxte", "Einhandäxte" } },
  { key = "axe2",    spell = 197,   en = { "Two-Handed Axes" },              de = { "Zweihandäxte" } },
  { key = "mace1",   spell = 198,   en = { "Maces", "One-Handed Maces" },    de = { "Streitkolben", "Einhandstreitkolben" } },
  { key = "mace2",   spell = 199,   en = { "Two-Handed Maces" },             de = { "Zweihandstreitkolben" } },
  { key = "dagger",  spell = 1180,  en = { "Daggers" },                      de = { "Dolche" } },
  { key = "fist",    spell = 15590, en = { "Fist Weapons" },                 de = { "Faustwaffen" } },
  { key = "polearm", spell = 200,   en = { "Polearms" },                     de = { "Stangenwaffen" } },
  { key = "staff",   spell = 227,   en = { "Staves" },                       de = { "Stäbe" } },
  { key = "bow",     spell = 264,   en = { "Bows" },                         de = { "Bogen", "Bögen" } },
  { key = "xbow",    spell = 5011,  en = { "Crossbows" },                    de = { "Armbrüste" } },
  { key = "gun",     spell = 266,   en = { "Guns" },                         de = { "Schusswaffen" } },
  { key = "thrown",  spell = 2567,  en = { "Thrown" },                       de = { "Wurfwaffen", "Wurfwaffe" } },
  { key = "wand",    spell = 5009,  en = { "Wands" },                        de = { "Zauberstäbe" } },
}

-- Welche Waffen jede Klasse überhaupt lernen kann (Classic-Regeln)
local CLASS_WEAPONS = {
  WARRIOR = { "sword1", "sword2", "axe1", "axe2", "mace1", "mace2", "dagger", "fist", "polearm", "staff", "bow", "xbow", "gun", "thrown" },
  PALADIN = { "sword1", "sword2", "axe1", "axe2", "mace1", "mace2", "polearm" },
  HUNTER  = { "sword1", "sword2", "axe1", "axe2", "dagger", "fist", "polearm", "staff", "bow", "xbow", "gun", "thrown" },
  ROGUE   = { "sword1", "mace1", "dagger", "fist", "bow", "xbow", "gun", "thrown" },
  PRIEST  = { "mace1", "dagger", "staff", "wand" },
  SHAMAN  = { "axe1", "axe2", "mace1", "mace2", "dagger", "fist", "staff" },
  MAGE    = { "sword1", "dagger", "staff", "wand" },
  WARLOCK = { "sword1", "dagger", "staff", "wand" },
  DRUID   = { "mace1", "mace2", "dagger", "fist", "staff" },
}

-- Waffenmeister in den Hauptstädten
local TRAINERS = {
  A = {
    { npc = "Woo Ping",           city = { en = "Stormwind", de = "Sturmwind" },     x = 57.1, y = 57.7,
      w = { "xbow", "dagger", "sword1", "sword2", "polearm", "staff" } },
    { npc = "Buliwyf Stonehand",  city = { en = "Ironforge", de = "Eisenschmiede" }, x = 61.2, y = 89.5,
      w = { "fist", "gun", "axe1", "axe2", "mace1", "mace2" } },
    { npc = "Bixi Wobblebonk",    city = { en = "Ironforge", de = "Eisenschmiede" }, x = 62.2, y = 89.6,
      w = { "xbow", "dagger", "thrown" } },
    { npc = "Ilyenia Moonfire",   city = { en = "Darnassus", de = "Darnassus" },     x = 57.6, y = 46.7,
      w = { "bow", "dagger", "fist", "staff", "thrown" } },
  },
  H = {
    { npc = "Sayoc / Hanashi",    city = { en = "Orgrimmar", de = "Orgrimmar" },     x = 81.0, y = 19.0,
      w = { "bow", "dagger", "fist", "axe1", "axe2", "staff", "thrown" } },
    { npc = "Ansekhwa",           city = { en = "Thunder Bluff", de = "Donnerfels" },
      w = { "gun", "mace1", "mace2", "staff" } },
    { npc = "Archibald",          city = { en = "Undercity", de = "Unterstadt" },    x = 57.0, y = 32.0,
      w = { "xbow", "dagger", "sword1", "sword2", "polearm" } },
  },
}

---------------------------------------------------------------------------
-- Auslesen
---------------------------------------------------------------------------
local function norm(s) return (s or ""):lower() end

local function SpellName(id)
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and n then return n end
  end
  if GetSpellInfo then return (GetSpellInfo(id)) end
end

local function SpellIcon(id)
  if C_Spell and C_Spell.GetSpellTexture then
    local ok, t = pcall(C_Spell.GetSpellTexture, id)
    if ok and t then return t end
  end
  if GetSpellTexture then return GetSpellTexture(id) end
end

local function Knows(id)
  if IsPlayerSpell then return IsPlayerSpell(id) end
  if IsSpellKnown then return IsSpellKnown(id) end
  return false
end

-- Header, die nicht in die Übersicht gehören (Sprachen, Klassenfertigkeiten, Rüstung)
local function SkipHeader(name)
  local n = norm(name)
  return n:find("sprach", 1, true) or n:find("language", 1, true)
      or n:find("klassen", 1, true) or n:find("class", 1, true)
      or n:find("rüstung", 1, true) or n:find("armor", 1, true)
end

-- Liest die Fertigkeitenliste: { {name, rank, max, header}, ... }
local function ReadSkills()
  local list = {}
  if not GetNumSkillLines then return list end
  if ExpandSkillHeader then pcall(ExpandSkillHeader, 0) end   -- eingeklappte Gruppen mitlesen
  local header
  for i = 1, GetNumSkillLines() do
    local name, isHeader, _, rank, temp, mod, max = GetSkillLineInfo(i)
    if name then
      if isHeader then
        header = name
      else
        list[#list + 1] = { name = name, rank = (rank or 0) + (temp or 0), bonus = mod or 0, max = max or 0, header = header }
      end
    end
  end
  return list
end

local function Trainer(key)
  local out = {}
  for _, t in ipairs(TRAINERS[ns.MyFaction()] or {}) do
    for _, w in ipairs(t.w) do
      if w == key then out[#out + 1] = t break end
    end
  end
  return out
end

local function CityName(t) return ns.IS_DE and t.city.de or t.city.en end

-- Baut die Zeilen: Waffen (Klasse) + weitere Fertigkeiten
local function Build()
  local skills = ReadSkills()
  local byName = {}
  for _, s in ipairs(skills) do byName[norm(s.name)] = s end

  local _, class = UnitClass("player")
  local allowed = {}
  for _, k in ipairs(CLASS_WEAPONS[class] or {}) do allowed[k] = true end

  local weapons, used = {}, {}
  for _, w in ipairs(WEAPONS) do
    if allowed[w.key] then
      local spellName = SpellName(w.spell)
      local s
      for _, cand in ipairs({ spellName, unpack(w.en) }) do
        if cand and byName[norm(cand)] then s = byName[norm(cand)] break end
      end
      if not s then
        for _, cand in ipairs(w.de) do
          if byName[norm(cand)] then s = byName[norm(cand)] break end
        end
      end
      if s then used[s] = true end
      weapons[#weapons + 1] = {
        key = w.key, name = (s and s.name) or spellName or w.en[#w.en], icon = SpellIcon(w.spell),
        skill = s, known = s ~= nil or Knows(w.spell),
      }
    end
  end
  -- gelernte zuerst (niedrigster Wert zuerst = da gibt's am meisten zu tun), dann ungelernte
  table.sort(weapons, function(a, b)
    if a.known ~= b.known then return a.known end
    if a.skill and b.skill then return (a.skill.rank / math.max(1, a.skill.max)) < (b.skill.rank / math.max(1, b.skill.max)) end
    return a.name < b.name
  end)

  local other = {}
  for _, s in ipairs(skills) do
    if not used[s] and s.max > 1 and not SkipHeader(s.header) then other[#other + 1] = s end
  end
  return weapons, other
end

---------------------------------------------------------------------------
-- Anzeige
---------------------------------------------------------------------------
local function BarColor(rank, max)
  if max <= 0 then return 0.5, 0.5, 0.5 end
  if rank >= max then return 0.25, 0.85, 0.3 end         -- am Maximum
  if max - rank <= 15 then return 1.0, 0.82, 0.0 end     -- fast da
  return 0.9, 0.3, 0.2                                     -- viel nachzuholen
end

local function Row(i)
  local r = rows[i]
  if r then return r end
  r = CreateFrame("Button", nil, frame)
  r:SetHeight(ROW_H)

  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(14, 14)
  r.icon:SetPoint("LEFT", 0, 0)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
  r.name:SetWidth(112)
  r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)

  r.bar = CreateFrame("StatusBar", nil, r)
  r.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  r.bar:SetPoint("LEFT", r, "LEFT", 136, 0)
  r.bar:SetPoint("RIGHT", r, "RIGHT", 0, 0)
  r.bar:SetHeight(13)
  r.bar.bg = r.bar:CreateTexture(nil, "BACKGROUND")
  r.bar.bg:SetAllPoints()
  r.bar.bg:SetColorTexture(0, 0, 0, 0.5)
  r.bar.text = r.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.bar.text:SetPoint("CENTER")

  r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  r.info:SetPoint("LEFT", r, "LEFT", 136, 0)
  r.info:SetPoint("RIGHT", r, "RIGHT", 0, 0)
  r.info:SetJustifyH("LEFT")
  r.info:SetWordWrap(false)

  r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  r.head:SetPoint("LEFT")

  r:SetScript("OnEnter", function(self)
    local d = self.data
    if not d then return end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine(d.name, 1, 0.82, 0)
    local s = d.skill
    if s then
      GameTooltip:AddLine(L.SK_VALUE:format(s.rank, s.max), 1, 1, 1)
      if s.bonus and s.bonus ~= 0 then GameTooltip:AddLine(L.SK_BONUS:format(s.bonus), 0.4, 0.8, 1) end
      local gain = s.rank - (baseline[s.name] or s.rank)
      if gain > 0 then GameTooltip:AddLine(L.SK_GAIN:format(gain), 0.25, 0.85, 0.3) end
      if d.key then
        if s.rank >= s.max then
          GameTooltip:AddLine(L.SK_CAPPED, 0.25, 0.85, 0.3, true)
        else
          GameTooltip:AddLine(L.SK_TO_CAP:format(s.max - s.rank), 1, 0.82, 0)
          GameTooltip:AddLine(L.SK_TIP, 0.8, 0.8, 0.8, true)
        end
      end
    elseif d.key then
      local ts = Trainer(d.key)
      if d.key == "wand" then
        GameTooltip:AddLine(L.SK_WAND, 0.8, 0.8, 0.8, true)
      elseif #ts == 0 then
        GameTooltip:AddLine(L.SK_NO_TRAINER, 0.8, 0.8, 0.8, true)
      else
        GameTooltip:AddLine(L.SK_LEARN_AT, 1, 1, 1)
        for _, t in ipairs(ts) do
          local where = CityName(t) .. (t.x and (" (%.1f, %.1f)"):format(t.x, t.y) or "")
          GameTooltip:AddDoubleLine(t.npc, where, 0.4, 0.8, 1, 0.9, 0.9, 0.9)
        end
        if d.key == "polearm" then GameTooltip:AddLine(L.SK_POLEARM, 1, 0.6, 0.15, true) end
      end
    end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  rows[i] = r
  return r
end

function ns.RefreshSkills()
  if not frame or not frame:IsShown() then return end
  local weapons, other = Build()
  local y, i = -30, 0

  local function place(r)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, y)
    r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, y)
  end
  local function header(text)
    i = i + 1
    local r = Row(i)
    r.data = nil
    place(r)
    r.icon:Hide(); r.name:Hide(); r.bar:Hide(); r.info:Hide()
    r.head:SetText("|cffe0b040" .. text .. "|r"); r.head:Show()
    r:Show()
    y = y - (ROW_H - 1)
  end
  local function line(d)
    i = i + 1
    local r = Row(i)
    r.data = d
    place(r)
    r.head:Hide()
    r.icon:SetTexture(d.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    r.icon:SetShown(d.icon ~= false)
    r.icon:SetDesaturated(not d.known)
    r.name:SetText(d.name); r.name:Show()
    local s = d.skill
    if s then
      if not baseline[s.name] then baseline[s.name] = s.rank end
      local gain = s.rank - baseline[s.name]
      r.name:SetTextColor(1, 1, 1)
      r.bar:SetMinMaxValues(0, math.max(1, s.max))
      r.bar:SetValue(math.min(s.rank, s.max))
      r.bar:SetStatusBarColor(BarColor(s.rank, s.max))
      r.bar.text:SetText(("%d / %d%s"):format(s.rank, s.max, gain > 0 and ("  |cff7fff7f+%d|r"):format(gain) or ""))
      r.bar:Show(); r.info:Hide()
    else
      r.name:SetTextColor(0.6, 0.6, 0.6)
      local ts = d.key and Trainer(d.key) or {}
      local txt
      if d.known then txt = L.SK_LEARNED                   -- gelernt, aber Wert nicht lesbar
      elseif d.key == "wand" then txt = L.SK_NOT_LEARNED
      elseif #ts > 0 then txt = L.SK_TRAINER_SHORT:format(CityName(ts[1]))
      else txt = L.SK_NOT_LEARNED end
      r.info:SetText(txt)
      r.bar:Hide(); r.info:Show()
    end
    r:Show()
    y = y - ROW_H
  end

  local level = UnitLevel("player") or 1
  header(L.SK_WEAPONS)
  for _, w in ipairs(weapons) do line(w) end
  if #other > 0 then
    y = y - 4
    header(L.SK_OTHER)
    for _, s in ipairs(other) do line({ name = s.name, skill = s, known = true, icon = false }) end
  end
  for k = i + 1, #rows do rows[k]:Hide() end

  local capped, total = 0, 0
  for _, w in ipairs(weapons) do
    if w.skill then total = total + 1; if w.skill.rank >= w.skill.max then capped = capped + 1 end end
  end
  frame.title:SetText(("%s  |cffffffff· %d/%d %s|r"):format(L.SK_TITLE, capped, total, L.SK_MAXED))
  if ns.db.skillsCollapsed then
    for k = 1, #rows do rows[k]:Hide() end
    frame:SetHeight(28)
    frame.minBtn:SetNormalTexture("Interface\\Buttons\\UI-PlusButton-Up")
    frame.minBtn:SetPushedTexture("Interface\\Buttons\\UI-PlusButton-Down")
  else
    frame:SetHeight(-y + 10)
    frame.minBtn:SetNormalTexture("Interface\\Buttons\\UI-MinusButton-Up")
    frame.minBtn:SetPushedTexture("Interface\\Buttons\\UI-MinusButton-Down")
  end
end

---------------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------------
local function SavePosition()
  local p, _, rp, x, y = frame:GetPoint()
  ns.db.skillsPoint = { p, rp, x, y }
end

function ns.ResetSkillsPosition()
  if not frame then return end
  frame:ClearAllPoints()
  frame:SetPoint("LEFT", UIParent, "LEFT", 40, 60)
  SavePosition()
end

function ns.InitSkills()
  frame = CreateFrame("Frame", "DreschersFieldGuideSkills", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  frame:SetWidth(WIDTH)
  frame:SetFrameStrata("MEDIUM")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition() end)
  if frame.SetBackdrop then
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    frame:SetBackdropColor(0.04, 0.04, 0.06, 0.85)
    frame:SetBackdropBorderColor(0.88, 0.69, 0.25, 0.8)
  end

  frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  frame.title:SetPoint("TOPLEFT", 10, -9)

  local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
  close:SetPoint("TOPRIGHT", 3, 3)
  close:SetScale(0.8)
  close:SetScript("OnClick", function() ns.ToggleSkills(false) end)

  local minBtn = CreateFrame("Button", nil, frame)
  minBtn:SetSize(14, 14)
  minBtn:SetPoint("RIGHT", close, "LEFT", -2, 0)
  minBtn:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
  minBtn:SetScript("OnClick", function()
    ns.db.skillsCollapsed = not ns.db.skillsCollapsed
    ns.RefreshSkills()
  end)
  frame.minBtn = minBtn

  local p = ns.db.skillsPoint
  if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else ns.ResetSkillsPosition() end

  -- Bei jedem Fertigkeitsanstieg, neuem Spruch oder Level-Up neu zeichnen
  for _, e in ipairs({ "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "PLAYER_LEVEL_UP", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED" }) do
    pcall(frame.RegisterEvent, frame, e)
  end
  local pending = false
  frame:SetScript("OnEvent", function()
    if pending then return end
    pending = true
    C_Timer.After(0.5, function() pending = false; ns.RefreshSkills() end)
  end)

  frame:SetShown(ns.db.skillsShown == true)
  ns.RefreshSkills()
end

function ns.ToggleSkills(show)
  if not frame then return end
  if show == nil then show = not frame:IsShown() end
  ns.db.skillsShown = show
  frame:SetShown(show)
  ns.RefreshSkills()
end
