local settings = require("settings")

-- Click: switch to the next enabled keyboard layout (helpers/input_source,
-- built here on first use and whenever its source is newer than the binary).
local HELPER_DIR = os.getenv("HOME") .. "/.config/sketchybar/helpers/input_source"
local HELPER = HELPER_DIR .. "/bin/input_source"
local BUILD_CMD = "cd " .. HELPER_DIR .. " && { [ bin/input_source -nt main.swift ] "
  .. "|| { mkdir -p bin && swiftc -O main.swift -o bin/input_source; }; }"

local keyboard = sbar.add("item", "keyboard", {
  position = "right",
  icon = { drawing = false },
  label = { font = settings.font },
})

sbar.add("event", "keyboard_change", "AppleSelectedInputSourcesChangedNotification")

local function short_name(name)
  if name:find("^U%.S%.") then return "US" end
  if name:find("^Croatian") then return "HR" end
  return name:sub(1, 2):upper()
end

local function render(out)
  local name = (out or ""):gsub("%s+$", "")
  if name ~= "" then keyboard:set({ label = { string = short_name(name) } }) end
end

local function update()
  sbar.exec(HELPER .. " current", render)
end

keyboard:subscribe({ "keyboard_change", "forced" }, update)
keyboard:subscribe("mouse.clicked", function()
  sbar.exec(HELPER .. " next", render)
end)

sbar.exec(BUILD_CMD, update)
