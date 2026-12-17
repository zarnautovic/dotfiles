local colors = require("colors")
local popup = require("helpers.popup")

-- Click: popup with the rest of today's and tomorrow's events (icalBuddy,
-- brew ical-buddy); a click on a row opens Calendar.
local POPUP_WIDTH = 300
local MAX_EVENTS = 10

local calendar = sbar.add("item", "calendar", {
  position = "right",
  update_freq = 30,
  icon = { string = "􀧞" },
})

local function update()
  calendar:set({ label = { string = os.date("%a %d %b %I:%M %p") } })
end

calendar:subscribe("routine", update)
calendar:subscribe("forced", update)

-- One line per event: "<day> at <start> - <end>\t<title>", or
-- "<day>\t<title>" for an all-day event.
local EVENTS_CMD = "/opt/homebrew/bin/icalBuddy -n -nc -nrd -b '' -ps '|\\t|' "
  .. "-po 'datetime,title' -iep 'datetime,title' -df '%a %d %b' -tf '%H:%M' "
  .. "-li " .. MAX_EVENTS .. " eventsToday+1"

local function open_calendar()
  sbar.exec("open -a Calendar")
  popup.close(calendar, function() sbar.remove("/calendar\\.row\\..*/") end)
end

local function add_row(i, props)
  props.width = POPUP_WIDTH
  local row = popup.row(calendar, "calendar.row." .. i, props)
  row:subscribe("mouse.clicked", open_calendar)
end

local function add_events()
  sbar.exec(EVENTS_CMD, function(out)
    local i, last_day = 0, nil
    for line in (out or ""):gmatch("[^\r\n]+") do
      local when, title = line:match("^(.-)\t(.*)$")
      if when then
        local day, time = when:match("^(.-) at (.*)$")
        day = day or when
        if day ~= last_day then
          i = i + 1
          add_row(i, { icon = { drawing = false }, label = { string = day, color = colors.accent } })
          last_day = day
        end
        i = i + 1
        add_row(i, {
          icon = { string = time or "all day", color = colors.grey, width = 100 },
          label = { string = title },
        })
      end
    end
    if i == 0 then
      i = 1
      add_row(i, { icon = { drawing = false }, label = { string = "No more events today or tomorrow", color = colors.grey } })
    end
    add_row(i + 1, { icon = { string = "􀉉" }, label = { string = "Open Calendar" } })
  end)
end

popup.attach(calendar, add_events, function()
  sbar.remove("/calendar\\.row\\..*/")
end)
