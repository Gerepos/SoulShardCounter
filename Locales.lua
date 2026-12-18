-- Localization. English is the default; other languages override single strings.

local _, ns = ...

local L = {
  TITLE = "Soul Shard Counter",
  TOOLTIP_COUNT = "Soul Shards: %d, free bag slots: %d",
  TOOLTIP_LOCKED = "Locked (/shard lock)",
  TOOLTIP_DRAG = "Drag to move",
  LOCKED = "Window locked.",
  UNLOCKED = "Window can be moved.",
  POSITION_RESET = "Position reset.",
  HELP = "|cffffffff/shard lock|r - lock or unlock, |cffffffff/shard reset|r - reset position",
}

if GetLocale() == "deDE" then
  L.TITLE = "Seelensplitter"
  L.TOOLTIP_COUNT = "Seelensplitter: %d, freie Taschenplätze: %d"
  L.TOOLTIP_LOCKED = "Fixiert (/shard lock)"
  L.TOOLTIP_DRAG = "Ziehen zum Verschieben"
  L.LOCKED = "Fenster fixiert."
  L.UNLOCKED = "Fenster verschiebbar."
  L.POSITION_RESET = "Position zurückgesetzt."
  L.HELP = "|cffffffff/shard lock|r - fixieren oder lösen, |cffffffff/shard reset|r - Position zurücksetzen"
end

ns.L = L
