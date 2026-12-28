local colors = require("colors")
local icons = require("icon_map")

local function read_command(cmd)
  local handle = io.popen(cmd)
  if not handle then return "" end
  local output = handle:read("*a") or ""
  handle:close()
  return output
end

local function lines(str)
  local t = {}
  for line in str:gmatch("[^\n]+") do
    table.insert(t, line)
  end
  return t
end

local workspace_items = {}
local workspaces = lines(read_command("aerospace list-workspaces --all"))
local focused_workspace = read_command("aerospace list-workspaces --focused"):match("[^\n]+")
local refresh_in_progress = false

local function update_spaces(windows)
  local icons_by_workspace = {}
  for _, window in ipairs(windows) do
    local workspace = window.workspace
    local app_name = window["app-name"]
    local app_icons = icons_by_workspace[workspace] or {}
    app_icons[#app_icons + 1] = icons[app_name] or app_name
    icons_by_workspace[workspace] = app_icons
  end

  for i, ws in ipairs(workspaces) do
    local is_focused = focused_workspace == ws
    local icon_color = is_focused and colors.space.text.active or colors.space.text.inactive
    local background_color = is_focused and colors.space.background.active or colors.space.background.inactive
    local app_icons = icons_by_workspace[ws] or {}

    workspace_items[i]:set({
      icon = {
        color = icon_color,
        string = ws,
      },
      label = {
        string = table.concat(app_icons, " "),
        drawing = #app_icons > 0,
        color = icon_color,
      },
      background = {
        color = background_color,
      },
    })
  end
end

local function refresh_spaces(env)
  if env.FOCUSED then
    focused_workspace = env.FOCUSED
  end
  if refresh_in_progress then return end

  refresh_in_progress = true
  sbar.exec("aerospace list-windows --all --json --format '%{workspace} %{app-name}'", function(windows, exit_code)
    refresh_in_progress = false
    if exit_code == 0 and type(windows) == "table" then
      update_spaces(windows)
    end
  end)
end

for i, ws in ipairs(workspaces) do
  local space = sbar.add("item", "space." .. i, {
    icon = {
      string = ws,
      color = colors.space.text.inactive,
    },
    background = {
      drawing = false,
      height = 24,
      corner_radius = 5,
    },
    label = {
      string = icons["zen"],
      drawing = false,
      font = "Sketchybar-App-Font:Regular:18",
    },
    padding_left = 2,
    padding_right = 2,
  })

  workspace_items[i] = space
end

sbar.add("event", "aerospace_workspace_change")
local refresh = sbar.add("item", "aerospace.refresh", {
  drawing = false,
  update_freq = 2,
})
refresh:subscribe({ "aerospace_workspace_change", "space_windows_change", "routine", "forced" }, refresh_spaces)
