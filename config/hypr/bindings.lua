-- Keep only your personal keybinding overrides here. Add new bindings or
-- unbind defaults before replacing them.

-- See current bindings and descriptions:
--   omarchy menu keybindings --print

-- To disable every Omarchy default binding, set this in
-- ~/.config/hypr/hyprland.lua before require("default.hypr.omarchy"), then add
-- only the bindings you want below:
--   omarchy_default_bindings = false

-- To disable all preinstalled app/webapp bindings, set:
--   omarchy_preinstalled_bindings = false

-- Add a new binding.
-- o.bind("SUPER + SHIFT + R", "SSH", "alacritty -e ssh your-server")

-- Change an existing binding by unbinding it first, then binding the key again.
-- This example changes SUPER+SPACE from the launcher to the Omarchy root menu.
-- hl.unbind("SUPER + SPACE")
-- o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle root")

-- Disable a default binding without replacing it.
-- hl.unbind("SUPER + SHIFT + B")

-- Logitech MX Keys examples:
-- o.bind("SUPER + SHIFT + S", nil, "omarchy-capture-screenshot")
-- o.bind("SUPER + H", nil, "voxtype record toggle")
-- o.bind("SUPER + PERIOD", nil, "omarchy-shell shell toggle omarchy.emojis")

hl.unbind("SUPER+SHIFT+B")
o.bind("SUPER+B", "helium", "helium-browser")

-- Tapping Super alone opens Spotlight (release bind, so Super+key combos don't trigger it).
hl.unbind("SUPER + SPACE")
o.bind("SUPER + Super_L", "Spotlight", "omarchy-shell shell toggle io.github.maajix.spotlight '{}'", { release = true })

hl.unbind("SUPER + SHIFT + F")
hl.unbind("SUPER + ALT + SHIFT + F")
o.bind("SUPER + E", "File manager", { omarchy = "nautilus" })
hl.unbind("SUPER + W")
o.bind("SUPER + Q", "Close window", hl.dsp.window.close())

-- Replaces the default SUPER+C universal copy.
hl.unbind("SUPER + C")
o.bind("SUPER + C", "Claude Code", { tui = os.getenv("HOME") .. "/.local/share/mise/installs/claude/latest/claude" })

-- Replaces the default SUPER+V universal paste.
hl.unbind("SUPER + V")
o.bind("SUPER + V", "VS Code", { launch = "code" })

-- Replace the default menu route with the visual theme picker.
hl.unbind("SUPER + SHIFT + CTRL + SPACE")
o.bind("SUPER + SHIFT + CTRL + SPACE", "Theme selector", os.getenv("HOME") .. "/.local/bin/omarchy-theme-picker")

-- Super + numpad digits switch workspaces alongside the number-row shortcuts.
-- Physical keycodes work with Num Lock on or off; bare numpad keys stay normal.
-- Numpad 0 selects workspace 10, matching the number-row 0 shortcut.
local numpad_workspace_codes = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }
for workspace, keycode in ipairs(numpad_workspace_codes) do
  o.bind("SUPER + code:" .. keycode, "Switch to workspace " .. workspace .. " (numpad)",
    hl.dsp.focus({ workspace = tostring(workspace) }))
end

-- Super + Ctrl + Alt + number swaps every window on the current workspace with
-- workspace N, then follows the moved windows to N.
function swap_workspace_with(target)
  local current = hl.get_active_workspace().id
  if current == target then return end

  local here, there = {}, {}
  for _, window in ipairs(hl.get_windows()) do
    local id = window.workspace and window.workspace.id
    if id == current then
      here[#here + 1] = window.address
    elseif id == target then
      there[#there + 1] = window.address
    end
  end

  for _, address in ipairs(here) do
    hl.dispatch(hl.dsp.window.move({ workspace = tostring(target), follow = false, window = "address:" .. address }))
  end
  for _, address in ipairs(there) do
    hl.dispatch(hl.dsp.window.move({ workspace = tostring(current), follow = false, window = "address:" .. address }))
  end
  hl.dispatch(hl.dsp.focus({ workspace = tostring(target) }))
end

for workspace = 1, 10 do
  local swap = function() swap_workspace_with(workspace) end
  o.bind("SUPER + CTRL + ALT + code:" .. (workspace + 9), "Swap workspace with " .. workspace, swap)
  o.bind("SUPER + CTRL + ALT + code:" .. numpad_workspace_codes[workspace], "Swap workspace with " .. workspace .. " (numpad)", swap)
end

-- Toggle Focus Mode (Do Not Disturb + Stay Awake).
o.bind("SUPER + D", "Focus mode", os.getenv("HOME") .. "/.local/bin/omarchy-focus-mode")

-- Global media controls routed through max.media's focused source.
o.bind("SUPER + P", "Media play/pause", "omarchy-shell -q max.media playPause", { locked = true })
o.bind("SUPER + BRACKETLEFT", "Previous track", "omarchy-shell -q max.media previous", { locked = true })
o.bind("SUPER + BRACKETRIGHT", "Next track", "omarchy-shell -q max.media next", { locked = true })
o.bind("SUPER + BACKSLASH", "Switch media source", "omarchy-shell -q max.media nextSource", { locked = true })

-- >>> spotlight setup tour (managed; rerun via "Run Setup Tour") >>>
o.bind("ALT + SPACE", "Spotlight", "omarchy-shell shell toggle io.github.maajix.spotlight '{}'")
-- <<< spotlight setup tour <<<
