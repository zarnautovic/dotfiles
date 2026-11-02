local colors = require("colors")

-- On/off toggle for macOS's built-in `caffeinate` (display + idle sleep).
-- Only a process whose command line is exactly `caffeinate -di` counts as
-- ours, so other tools' caffeinate runs (e.g. Claude Code's `-i -t 300`)
-- are never matched or killed. Starting it by hand in a terminal with the
-- same flags is picked up by the bar too.
local MATCH = "'^caffeinate -di$'"

local ICON_ON = "󰅶"  -- nf-md-coffee
local ICON_OFF = "󰛊" -- nf-md-coffee_outline

local caffeine = sbar.add("item", "caffeine", {
  position = "right",
  update_freq = 10,
  icon = { string = ICON_OFF, font = { size = 18.0 } },
  label = { drawing = false },
})

local function render(out)
  if (out or ""):find("on") then
    caffeine:set({ icon = { string = ICON_ON, color = colors.accent } })
  else
    caffeine:set({ icon = { string = ICON_OFF, color = colors.white } })
  end
end

local function update()
  sbar.exec("pgrep -qf " .. MATCH .. " && echo on || echo off", render)
end

-- stdout/stderr go to /dev/null so the backgrounded caffeinate doesn't hold
-- sbar.exec's pipe open (the callback would never fire).
local TOGGLE_CMD = "if pgrep -qf " .. MATCH .. "; then pkill -f " .. MATCH .. "; echo off; "
  .. "else caffeinate -di >/dev/null 2>&1 & echo on; fi"

caffeine:subscribe("mouse.clicked", function()
  sbar.exec(TOGGLE_CMD, render)
end)

caffeine:subscribe({ "routine", "forced", "system_woke" }, update)
