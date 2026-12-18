-- Soul Shard Counter: small transparent window with the Soul Shard icon and
-- the count next to it. Active for Warlocks only. Lua 5.1, no libraries.
--
-- Color of the count:
--   below 10           red    (too few)
--   10 to 15           green
--   above 15           yellow
--   above 15 with 5 or fewer free bag slots: red

local ADDON_NAME, ns = ...
local L = ns.L

local SOUL_SHARD_ID = 6265
local ICON_SIZE = 32
-- WoW Forever has a sixth bag slot (index 5) that also accepts soul bags.
-- Bank bags start at 6.
local NUM_BAGS = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4

local LOW = 10        -- below: red
local HIGH = 15       -- above: yellow
local FEW_FREE = 5    -- this few free slots turn "too many" red

local RED = { 1, 0.2, 0.2 }
local GREEN = { 0.2, 1, 0.2 }
local YELLOW = { 1, 0.85, 0 }

local db
local frame, countText

local function Print(msg)
  print("|cff9482c9" .. L.TITLE .. ":|r " .. msg)
end

-- Values can be secret in WoW Forever. Secret = unknown.
local function SafeNumber(v)
  if issecretvalue and issecretvalue(v) then return nil end
  if type(v) ~= "number" then return nil end
  return v
end

---------------------------------------------------------------------------
-- Counting
---------------------------------------------------------------------------

local function GetNumSlots(bag)
  if C_Container and C_Container.GetContainerNumSlots then
    return SafeNumber(C_Container.GetContainerNumSlots(bag)) or 0
  end
  return SafeNumber(GetContainerNumSlots(bag)) or 0
end

-- Free slots and bag family (0 = normal bag).
local function GetFree(bag)
  local free, family
  if C_Container and C_Container.GetContainerNumFreeSlots then
    free, family = C_Container.GetContainerNumFreeSlots(bag)
  else
    free, family = GetContainerNumFreeSlots(bag)
  end
  return SafeNumber(free) or 0, SafeNumber(family) or 0
end

local function GetSlotItem(bag, slot)
  if C_Container and C_Container.GetContainerItemInfo then
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info then return nil end
    return SafeNumber(info.itemID), SafeNumber(info.stackCount) or 1
  end
  local _, count = GetContainerItemInfo(bag, slot)
  return SafeNumber(GetContainerItemID(bag, slot)), SafeNumber(count) or 1
end

-- Returns the shard count and the free slots in normal bags.
-- Free slots in soul bags are ignored, only shards fit there.
local function Scan()
  local shards, free = 0, 0
  for bag = 0, NUM_BAGS do
    local slots = GetNumSlots(bag)
    if slots > 0 then
      local bagFree, family = GetFree(bag)
      if family == 0 then free = free + bagFree end
      for slot = 1, slots do
        local id, count = GetSlotItem(bag, slot)
        if id == SOUL_SHARD_ID then shards = shards + count end
      end
    end
  end
  return shards, free
end

local function ColorFor(shards, free)
  if shards < LOW then return RED end
  if shards <= HIGH then return GREEN end
  if free <= FEW_FREE then return RED end
  return YELLOW
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------

local lastShards, lastFree = 0, 0

local function Update()
  if not frame then return end
  local shards, free = Scan()
  lastShards, lastFree = shards, free
  countText:SetText(shards)
  countText:SetTextColor(unpack(ColorFor(shards, free)))
  frame:SetWidth(ICON_SIZE + 6 + countText:GetStringWidth())
end

local function SavePosition()
  local point, _, relPoint, x, y = frame:GetPoint(1)
  db.pos = { point = point, relPoint = relPoint, x = x, y = y }
end

local function ApplyPosition()
  frame:ClearAllPoints()
  if db.pos then
    frame:SetPoint(db.pos.point, UIParent, db.pos.relPoint, db.pos.x, db.pos.y)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
  end
end

local function CreateWindow()
  frame = CreateFrame("Frame", "SoulShardCounterFrame", UIParent)
  frame:SetSize(ICON_SIZE * 2, ICON_SIZE)
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self)
    if not db.locked then self:StartMoving() end
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePosition()
  end)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
    GameTooltip:AddLine(L.TITLE)
    GameTooltip:AddLine(string.format(L.TOOLTIP_COUNT, lastShards, lastFree), 1, 1, 1)
    GameTooltip:AddLine(db.locked and L.TOOLTIP_LOCKED or L.TOOLTIP_DRAG, 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
  ApplyPosition()

  local icon = frame:CreateTexture(nil, "ARTWORK")
  icon:SetSize(ICON_SIZE, ICON_SIZE)
  icon:SetPoint("LEFT", frame, "LEFT", 0, 0)
  icon:SetTexture((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(SOUL_SHARD_ID))
    or (GetItemIcon and GetItemIcon(SOUL_SHARD_ID))
    or "Interface\\Icons\\INV_Misc_Gem_Amethyst_02")

  -- Digits as tall as the icon.
  countText = frame:CreateFontString(nil, "OVERLAY")
  countText:SetFont(STANDARD_TEXT_FONT, ICON_SIZE, "OUTLINE")
  countText:SetPoint("LEFT", icon, "RIGHT", 6, 0)
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

SLASH_SOULSHARDCOUNTER1 = "/shard"
SlashCmdList.SOULSHARDCOUNTER = function(msg)
  if not db then return end
  local cmd = (msg or ""):lower():match("^%s*(%S*)")
  if cmd == "lock" then
    db.locked = not db.locked
    Print(db.locked and L.LOCKED or L.UNLOCKED)
  elseif cmd == "reset" then
    db.pos = nil
    ApplyPosition()
    Print(L.POSITION_RESET)
  else
    Print(L.HELP)
  end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1)
  if event == "ADDON_LOADED" then
    if arg1 ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")

    local _, class = UnitClass("player")
    if class ~= "WARLOCK" then return end -- not a Warlock: show nothing

    SoulShardCounterDB = SoulShardCounterDB or {}
    db = SoulShardCounterDB

    CreateWindow()
    self:RegisterEvent("PLAYER_ENTERING_WORLD")
    -- BAG_UPDATE_DELAYED fires once after all bag changes.
    self:RegisterEvent("BAG_UPDATE_DELAYED")
  else
    Update()
  end
end)
