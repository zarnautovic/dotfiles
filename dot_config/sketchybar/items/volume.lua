local colors = require("colors")
local popup = require("helpers.popup")

-- Click: popup with a volume slider, mute and the output devices
-- (SwitchAudioSource, brew switchaudio-osx). Scroll over the item: volume.
local POPUP_WIDTH = 250

local volume = sbar.add("item", "volume", { position = "right" })

local slider = sbar.add("slider", "volume.slider", POPUP_WIDTH, {
  position = "popup.volume",
  slider = {
    highlight_color = colors.accent,
    background = { height = 6, corner_radius = 3, color = colors.item_bg },
    knob = { string = "􀀁", drawing = true },
  },
  background = { drawing = false },
  click_script = 'osascript -e "set volume output volume $PERCENTAGE"',
})

local mute = popup.row(volume, "volume.mute", {
  width = POPUP_WIDTH,
  icon = { string = "􀊣" },
})

local function render_mute()
  sbar.exec("osascript -e 'output muted of (get volume settings)'", function(out)
    local muted = (out or ""):find("true") ~= nil
    mute:set({ label = { string = muted and "Unmute" or "Mute" } })
  end)
end

mute:subscribe("mouse.clicked", function()
  sbar.exec("osascript -e 'set volume output muted not (output muted of (get volume settings))'", render_mute)
end)

local function add_devices()
  sbar.exec("SwitchAudioSource -c -t output", function(current)
    current = (current or ""):gsub("%s+$", "")
    sbar.exec("SwitchAudioSource -a -t output", function(list)
      local i = 0
      for device in (list or ""):gmatch("[^\r\n]+") do
        i = i + 1
        local row = popup.row(volume, "volume.device." .. i, {
          width = POPUP_WIDTH,
          icon = { string = device == current and "􀆅" or "", width = 20 },
          label = { string = device, color = device == current and colors.accent or colors.white },
        })
        row:subscribe("mouse.clicked", function()
          sbar.exec("SwitchAudioSource -t output -s " .. popup.shell_quote(device), function()
            sbar.set("/volume\\.device\\..*/", { icon = { string = "" }, label = { color = colors.white } })
            row:set({ icon = { string = "􀆅" }, label = { color = colors.accent } })
          end)
        end)
      end
    end)
  end)
end

popup.attach(volume, function()
  render_mute()
  add_devices()
end, function()
  sbar.remove("/volume\\.device\\..*/")
end)

volume:subscribe("volume_change", function(env)
  local v = tonumber(env.INFO) or 0
  local icon
  if v >= 60 then     icon = "􀊩"
  elseif v >= 30 then icon = "􀊥"
  elseif v >= 1 then  icon = "􀊡"
  else                icon = "􀊣" end
  volume:set({ icon = { string = icon }, label = { string = v .. "%" } })
  slider:set({ slider = { percentage = v } })
end)

-- One fixed step per scroll event, whatever the size of the delta, so a
-- trackpad flick does not jump the volume.
volume:subscribe("mouse.scrolled", function(env)
  local delta = tonumber(env.SCROLL_DELTA) or 0
  if delta == 0 then return end
  local step = delta > 0 and 3 or -3
  sbar.exec('osascript -e "set volume output volume (output volume of (get volume settings) + ' .. step .. ')"')
end)
