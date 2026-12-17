local colors = require("colors")

-- Shared popup behaviour: a click on the item opens or closes its popup,
-- and the mouse leaving the bar closes it.
local M = {}

M.style = {
  align = "right",
  blur_radius = 10,
  background = {
    color = colors.bar,
    border_color = colors.item_bg,
    border_width = 2,
    corner_radius = 8,
  },
}

-- A row in the popup of `parent`: text only, no item background.
function M.row(parent, name, props)
  props = props or {}
  props.position = "popup." .. parent.name
  props.background = props.background or { drawing = false }
  return sbar.add("item", name, props)
end

-- An item whose popup has no rows yet has no popup in its query.
function M.is_open(item)
  local p = item:query().popup
  return p ~= nil and p.drawing == "on"
end

function M.close(item, on_close)
  if not M.is_open(item) then return end
  item:set({ popup = { drawing = false } })
  if on_close then on_close() end
end

-- on_open fills the popup each time it opens, so its rows are current.
function M.attach(item, on_open, on_close)
  item:set({ popup = M.style })
  item:subscribe("mouse.clicked", function(env)
    if M.is_open(item) then
      M.close(item, on_close)
    else
      on_open(env)
      item:set({ popup = { drawing = true } })
    end
  end)
  item:subscribe("mouse.exited.global", function()
    M.close(item, on_close)
  end)
end

-- Single-quotes a string for sh, for names like "Zlatan’s AirPods Pro".
function M.shell_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

return M
