local colors = require("colors")
local settings = require("settings")
local icon_map = require("helpers.icon_map")

sbar.add("event", "aerospace_workspace_change")
sbar.add("event", "aerospace_windows_change")

-- Workspace list at startup. io.popen is fine here (startup); never inside a callback.
local handle = io.popen("aerospace list-workspaces --all 2>/dev/null")
local workspaces = {}
if handle then
  for line in handle:lines() do
    local sid = line:gsub("%s+$", "")
    if sid ~= "" then workspaces[#workspaces + 1] = sid end
  end
  handle:close()
end

local spaces = {}               -- sid -> item
local focused_workspace = nil   -- set on each workspace_change
local visible = {}              -- sid -> true for the workspace shown on each monitor

for _, sid in ipairs(workspaces) do
  spaces[sid] = sbar.add("item", "space." .. sid, {
    position = "left",
    icon = { string = sid },
    label = {
      font = settings.app_font,
      padding_right = 20,
      y_offset = -1,
    },
    click_script = "aerospace workspace " .. sid,
  })
end

-- Highlight the focused workspace (same colors as the old plugin); the workspace
-- visible on the other monitor gets the plain item background.
local function update_highlight(env)
  focused_workspace = env.FOCUSED_WORKSPACE
  visible = {}
  for sid in (env.VISIBLE_WORKSPACES or ""):gmatch("[^,]+") do visible[sid] = true end

  for sid, space in pairs(spaces) do
    if sid == focused_workspace then
      space:set({
        background = { drawing = true, color = colors.accent },
        icon = { color = colors.bar },
        label = { color = colors.bar },
      })
    elseif visible[sid] then
      space:set({
        background = { drawing = true, color = colors.item_bg },
        icon = { color = colors.accent },
        label = { color = colors.accent },
      })
    else
      space:set({
        background = { drawing = false },
        icon = { color = colors.accent },
        label = { color = colors.accent },
      })
    end
  end
end

-- App-icon strips for every workspace from a single aerospace call (one snapshot,
-- so strips can't go stale against each other); hide empty workspaces that aren't
-- on screen.
local function update_windows()
  sbar.exec("aerospace list-windows --all --format '%{workspace}|%{app-name}' 2>/dev/null", function(out)
    local apps = {}  -- sid -> set of app names
    for line in (out or ""):gmatch("[^\n]+") do
      local sid, app = line:match("^([^|]+)|(.-)%s*$")
      if sid and app ~= "" then
        apps[sid] = apps[sid] or {}
        apps[sid][app] = true
      end
    end

    for sid, space in pairs(spaces) do
      local names = {}
      for app in pairs(apps[sid] or {}) do names[#names + 1] = app end
      if #names == 0 and sid ~= focused_workspace and not visible[sid] then
        space:set({ drawing = false })
      else
        table.sort(names)
        local strip = ""
        for _, app in ipairs(names) do
          strip = strip .. " " .. (icon_map[app] or ":default:")
        end
        space:set({ drawing = true, label = { string = strip } })
      end
    end
  end)
end

-- Draw each workspace only on the bar of the monitor AeroSpace put it on
-- (workspace-to-monitor-force-assignment). AeroSpace's nsscreen-screens-id
-- is the same number as SketchyBar's display arrangement-id.
local function assign_displays()
  sbar.exec("aerospace list-workspaces --all --format '%{workspace} %{monitor-appkit-nsscreen-screens-id}' 2>/dev/null",
    function(out)
      for sid, display in (out or ""):gmatch("(%S+) (%d+)") do
        if spaces[sid] then spaces[sid]:set({ display = tonumber(display) }) end
      end
    end)
end

-- Replay the same triggers aerospace.toml fires, so highlight + icons populate
-- without waiting for the first workspace switch.
local function refresh()
  assign_displays()
  sbar.exec("sketchybar --trigger aerospace_workspace_change"
    .. " FOCUSED_WORKSPACE=$(aerospace list-workspaces --focused 2>/dev/null)"
    .. " VISIBLE_WORKSPACES=$(aerospace list-workspaces --monitor all --visible 2>/dev/null | paste -sd, -)"
    .. "; sketchybar --trigger aerospace_windows_change")
end

local observer = sbar.add("item", "space.observer", { drawing = false, updates = true })

-- Fired by aerospace.toml: exec-on-workspace-change and on-focus-changed.
observer:subscribe("aerospace_workspace_change", update_highlight)
observer:subscribe("aerospace_windows_change", update_windows)

-- Backup for windows opened/closed without a focus change (e.g. on a workspace
-- that isn't on screen). macOS reports it before AeroSpace has placed the window.
observer:subscribe("space_windows_change", function()
  sbar.exec("sleep 0.5", update_windows)
end)

-- Monitor plugged/unplugged or wake: AeroSpace re-homes workspaces asynchronously,
-- so give it a moment before re-reading the assignment.
observer:subscribe({ "display_change", "system_woke" }, function()
  sbar.exec("sleep 1", refresh)
end)

refresh()
