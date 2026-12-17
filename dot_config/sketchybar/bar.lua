local colors = require("colors")

sbar.bar({
  position = "top",
  height = 40,
  blur_radius = 10,
  color = colors.bar,
  -- Until the display check below has run, keep the safe choice for the
  -- MacBook screen.
  topmost = "on",
})

-- macOS 27.2+ on the MacBook's notched screen: MenuBarAgent keeps an
-- invisible window (layer 25) over the top of the screen while the menu bar
-- is auto-hidden. Below it, clicks on the bar never reach us and drop the
-- native menu bar instead. topmost=on puts the bar on that layer, in front
-- of it, but then the native menu bar (layer 24) slides down behind the bar.
-- https://github.com/FelixKratz/SketchyBar/issues/852
--
-- External monitors have no such window (checked on 2026-12-17 with two
-- Dells), so there topmost=off keeps both the bar's clicks and the native
-- menu bar working. topmost applies to every display, so it is "on" whenever
-- the built-in screen is active, and also when AeroSpace cannot answer.
-- Drop this once a SketchyBar release ships PR #892, which fixes both.
local TOPMOST_CMD = "if ! names=$(aerospace list-monitors --format '%{monitor-name}' 2>/dev/null); then echo on; "
  .. "elif printf '%s\\n' \"$names\" | grep -qi 'built-in'; then echo on; "
  .. "else echo off; fi"

local function update_topmost()
  sbar.exec(TOPMOST_CMD, function(out)
    sbar.bar({ topmost = (out or ""):find("off") and "off" or "on" })
  end)
end

local observer = sbar.add("item", "topmost.observer", { drawing = false, updates = true })

-- AeroSpace needs a moment to see a new monitor, as in items/aerospace.lua.
observer:subscribe({ "display_change", "system_woke" }, function()
  sbar.exec("sleep 1", update_topmost)
end)

update_topmost()
