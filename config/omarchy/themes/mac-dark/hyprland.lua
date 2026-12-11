-- Mac Dark: squircle window corners, deep ambient drop shadows, 1px hairline
-- borders, and frosted backdrop blur for shell overlays (Spotlight manages its
-- own Wayland rounded-card blur automatically via decoration.blur.enabled).
local active_border_color = "rgba(0a84ffcc)"
local inactive_border_color = "rgba(ffffff24)"

hl.config({
  general = {
    border_size = 1,
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },

  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
  },

  decoration = {
    rounding = 10,
    rounding_power = 3,

    shadow = {
      enabled = true,
      range = 26,
      render_power = 3,
      color = "rgba(00000070)",
      color_inactive = "rgba(00000040)",
    },
  },
})

require("default.hypr.glass")()

hl.layer_rule({
  match = {
    namespace = "^(omarchy-menu|omarchy-notifications|omarchy-osd|omarchy-polkit|omarchy-reminders|omarchy-clipboard|omarchy-emojis|omarchy-image-selector|omarchy-keyboard-panel|omarchy-network-qr)$",
  },
  blur = true,
  ignore_alpha = 0.25,
})
