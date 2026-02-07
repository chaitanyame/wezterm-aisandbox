local wezterm = require "wezterm"
local act = wezterm.action
local mux = wezterm.mux

local resurrect = wezterm.plugin.require("https://github.com/MLFlexer/resurrect.wezterm")

local config = wezterm.config_builder()

-- ── Appearance ──────────────────────────────────────────────
config.color_scheme = "Monokai Pro (Gogh)"

-- Override pane border color to cyan
local scheme = wezterm.color.get_builtin_schemes()["Monokai Pro (Gogh)"]
if scheme then
  scheme.split = "#008b8b"
  config.color_schemes = { ["Monokai Pro (Gogh)"] = scheme }
end

config.font = wezterm.font_with_fallback {
  { family = "Cascadia Code", harfbuzz_features = { "calt=1", "liga=1" } },
  "Consolas",
}
config.font_size = 11.0

config.window_background_opacity = 1.0
config.win32_system_backdrop = "Disable"
config.text_background_opacity = 1.0

config.window_decorations = "RESIZE"
config.window_close_confirmation = "NeverPrompt"
config.window_padding = { left = 4, right = 4, top = 2, bottom = 0 }

config.default_cursor_style = "BlinkingBar"
config.cursor_blink_rate = 500

config.inactive_pane_hsb = { saturation = 0.8, brightness = 0.7 }

config.use_fancy_tab_bar = false
config.tab_bar_at_bottom = true

config.front_end = "WebGpu"
config.animation_fps = 60
config.max_fps = 120

config.scrollback_lines = 20000

-- ── Tab title: show process-aware labels ────────────────────
wezterm.on("format-tab-title", function(tab)
  local pane = tab.active_pane
  local title = pane.title or ""
  local proc = pane.foreground_process_name or ""

  if proc:find("claude") or title:find("claude") then
    return " Claude "
  elseif proc:find("copilot") or title:find("copilot") then
    return " Copilot "
  elseif proc:find("wsl") or proc:find("bash") or title:find("Ubuntu") then
    return " WSL "
  elseif proc:find("pwsh") or proc:find("powershell") then
    return " Terminal "
  else
    return " " .. (pane.title or "Shell") .. " "
  end
end)

-- ── Docker Sandbox Helper ────────────────────────────────────
local home = os.getenv("USERPROFILE") or ""
local sandbox_script = home .. "\\.wezterm-sandbox\\sandbox.ps1"
local sandbox_container = nil

local function start_sandbox(project_dir)
  local handle = io.popen('pwsh.exe -NoProfile -Command "& \'' .. sandbox_script .. '\' -ProjectDir \'' .. project_dir .. '\'"')
  if not handle then return nil end
  local result = handle:read("*a"):gsub("%s+$", "")
  handle:close()
  if result == "" then return nil end
  return result
end

local function is_project_dir(cwd)
  if not cwd or cwd == "" or cwd == home or cwd == home .. "\\" then return false end
  return true
end

-- ── Leader + Keybindings ────────────────────────────────────
config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 3000 }

config.keys = {
  { key = "t", mods = "LEADER", action = act.SpawnTab "CurrentPaneDomain" },
  { key = "-", mods = "LEADER", action = act.SplitVertical { domain = "CurrentPaneDomain" } },
  { key = "\\", mods = "LEADER", action = act.SplitHorizontal { domain = "CurrentPaneDomain" } },

  { key = "LeftArrow",  mods = "LEADER", action = act.ActivatePaneDirection "Left" },
  { key = "RightArrow", mods = "LEADER", action = act.ActivatePaneDirection "Right" },
  { key = "UpArrow",    mods = "LEADER", action = act.ActivatePaneDirection "Up" },
  { key = "DownArrow",  mods = "LEADER", action = act.ActivatePaneDirection "Down" },

  { key = "[", mods = "LEADER", action = act.ActivateCopyMode },

  -- Tab navigation
  { key = "n", mods = "LEADER", action = act.ActivateTabRelative(1) },
  { key = "p", mods = "LEADER", action = act.ActivateTabRelative(-1) },
  { key = "1", mods = "LEADER", action = act.ActivateTab(0) },
  { key = "2", mods = "LEADER", action = act.ActivateTab(1) },
  { key = "3", mods = "LEADER", action = act.ActivateTab(2) },
  { key = "4", mods = "LEADER", action = act.ActivateTab(3) },
  { key = "5", mods = "LEADER", action = act.ActivateTab(4) },
  { key = "6", mods = "LEADER", action = act.ActivateTab(5) },
  { key = "7", mods = "LEADER", action = act.ActivateTab(6) },
  { key = "8", mods = "LEADER", action = act.ActivateTab(7) },
  { key = "9", mods = "LEADER", action = act.ActivateTab(8) },

  -- Command palette
  { key = " ", mods = "LEADER", action = act.ActivateCommandPalette },

  {
    key = "s",
    mods = "LEADER",
    action = wezterm.action_callback(function(win, pane)
      resurrect.state_manager.save_state(resurrect.workspace_state.get_workspace_state())
      win:toast_notification("WezTerm", "Workspace saved!", nil, 2000)
    end),
  },
  {
    key = "l",
    mods = "LEADER",
    action = wezterm.action_callback(function(win, pane)
      resurrect.fuzzy_loader.fuzzy_load(win, pane, function(id, label)
        id = string.match(id, "([%w%-%._/\\]+)$")
        id = string.match(id, "(.+)%..+$") or id
        local state = resurrect.state_manager.load_state(id, "workspace")
        resurrect.workspace_state.restore_workspace(state, {
          relative = true,
          restore_text = true,
          on_pane_restore = resurrect.tab_state.default_on_pane_restore,
        })
      end)
    end),
  },

  -- Docker sandbox management
  {
    key = "x",
    mods = "LEADER",
    action = wezterm.action_callback(function(win, pane)
      if sandbox_container then
        os.execute("docker stop " .. sandbox_container)
        win:toast_notification("WezTerm", "Sandbox stopped: " .. sandbox_container, nil, 2000)
        sandbox_container = nil
      else
        win:toast_notification("WezTerm", "No sandbox running", nil, 2000)
      end
    end),
  },
  {
    key = "r",
    mods = "LEADER",
    action = wezterm.action_callback(function(win, pane)
      if sandbox_container then
        os.execute("docker restart " .. sandbox_container)
        win:toast_notification("WezTerm", "Sandbox restarted: " .. sandbox_container, nil, 2000)
      else
        win:toast_notification("WezTerm", "No sandbox running", nil, 2000)
      end
    end),
  },
}

-- ── Quality of Life ─────────────────────────────────────────
config.skip_close_confirmation_for_processes_named = {
  "bash", "sh", "zsh", "fish", "cmd.exe", "pwsh.exe", "powershell.exe", "wsl.exe", "docker.exe",
}

config.mouse_bindings = {
  {
    event = { Up = { streak = 1, button = "Left" } },
    mods = "CTRL",
    action = act.OpenLinkAtMouseCursor,
  },
}

resurrect.state_manager.periodic_save({
  interval_seconds = 300,
  save_workspaces = true,
  save_windows = true,
  save_tabs = true,
})

wezterm.on("gui-startup", function(cmd)
  local cwd = cmd and cmd.cwd or nil
  local tab, pane1, window = mux.spawn_window(cmd or {})

  if cwd and is_project_dir(cwd) then
    -- Sandbox mode: start Docker container
    local container = start_sandbox(cwd)
    sandbox_container = container

    if container then
      -- 2x2 grid: AI panes in Docker, terminal local
      -- Spawn each pane with pwsh.exe -Command to avoid send_text race conditions
      local docker_cmd = "docker exec -it -w /workspace " .. container

      local pane2 = pane1:split { direction = "Right", size = 0.5,
        args = { "pwsh.exe", "-NoExit", "-Command", docker_cmd .. ' bash -lc "copilot --yolo"' } }
      -- Pane 3: Claude via WSL bash (host credentials, separate from Docker Claude)
      local pane3 = pane1:split { direction = "Bottom", size = 0.5,
        args = { "wsl.exe", "-d", "Ubuntu", "--exec", "bash", "-lc", "claude --dangerously-skip-permissions; exec bash -l" } }
      local pane4 = pane2:split { direction = "Bottom", size = 0.5, args = { "pwsh.exe" } }

      -- Pane 1 uses send_text since it's the initial pane (already has a shell)
      wezterm.sleep_ms(500)
      pane1:send_text(docker_cmd .. " bash -lc \"claude --dangerously-skip-permissions\"\r\n")
    else
      -- Fallback: Docker failed, run local
      local pane2 = pane1:split { direction = "Right", size = 0.5 }
      local pane3 = pane1:split { direction = "Bottom", size = 0.5 }
      local pane4 = pane2:split { direction = "Bottom", size = 0.5, args = { "pwsh.exe" } }
      pane1:send_text("claude --dangerously-skip-permissions\r\n")
      pane2:send_text("copilot --yolo\r\n")
    end
  else
    -- Local mode: no project dir, run everything locally
    local pane2 = pane1:split { direction = "Right", size = 0.5 }
    local pane3 = pane1:split {
      direction = "Bottom",
      size = 0.5,
      args = { "wsl.exe", "-d", "Ubuntu", "--exec", "bash", "-lc", "claude --dangerously-skip-permissions; exec bash -l" },
    }
    local pane4 = pane2:split { direction = "Bottom", size = 0.5, args = { "pwsh.exe" } }
    pane1:send_text("claude --dangerously-skip-permissions\r\n")
    pane2:send_text("copilot --yolo\r\n")
  end

  window:gui_window():maximize()
end)

return config
