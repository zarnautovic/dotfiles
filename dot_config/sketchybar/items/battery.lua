local colors = require("colors")
local popup = require("helpers.popup")

-- Click: popup with the power source, charge state and time left (pmset).
local POPUP_WIDTH = 220

local battery = sbar.add("item", "battery", {
  position = "right",
  update_freq = 120,
})

local function update()
  sbar.exec("pmset -g batt", function(out)
    out = out or ""
    local pct = tonumber(out:match("(%d+)%%"))
    if not pct then return end
    local charging = out:find("AC Power") ~= nil

    local icon
    if charging then        icon = "􀢋"
    elseif pct >= 90 then    icon = "􀛨"
    elseif pct >= 60 then    icon = "􀺸"
    elseif pct >= 30 then    icon = "􀺶"
    elseif pct >= 10 then    icon = "􀛩"
    else                     icon = "􀛪" end

    battery:set({ icon = { string = icon }, label = { string = pct .. "%" } })
  end)
end

battery:subscribe({ "routine", "forced", "system_woke", "power_source_change" }, update)

-- "Now drawing from 'AC Power'" and "...\t100%; charged; 0:00 remaining ...".
local function add_rows()
  sbar.exec("pmset -g batt", function(out)
    out = out or ""
    local source = out:match("from '([^']+)'") or "unknown"
    local state = out:match("%d+%%; ([^;]+);") or "unknown"
    local left = out:match("; (%d+:%d+) remaining")
    local rows = {
      { "Power source", source },
      { "State", state },
    }
    if left and left ~= "0:00" then
      rows[#rows + 1] = { state == "charging" and "Until full" or "Time left", left }
    end
    for i, r in ipairs(rows) do
      popup.row(battery, "battery.row." .. i, {
        width = POPUP_WIDTH,
        icon = { string = r[1], color = colors.grey, width = 110 },
        label = { string = r[2] },
      })
    end
  end)
end

popup.attach(battery, add_rows, function()
  sbar.remove("/battery\\.row\\..*/")
end)
