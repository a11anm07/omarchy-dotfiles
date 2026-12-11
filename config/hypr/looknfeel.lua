-- Change the default Omarchy look'n'feel.

-- https://wiki.hypr.land/Configuring/Basics/Variables/#general
-- hl.config({
--   general = {
--     -- No gaps between windows or borders.
--     gaps_in = 0,
--     gaps_out = 0,
--     border_size = 0,
--
--     -- Change to niri-like side-scrolling layout.
--     layout = "scrolling",
--   },
-- })

-- macOS Spaces-inspired workspace transitions.
-- Hyprland animation speed is in deciseconds: 5 = 500 ms.
-- Ease-out rather than ease-in-out: when a three-finger swipe is released,
-- this animation finishes it, and a curve that starts from rest makes the
-- workspace stall the moment your fingers lift. Starting fast carries the
-- swipe's momentum on and glides to a stop, like macOS.
hl.curve("macOSSpaces", {
  type = "bezier",
  points = { { 0.25, 0.8 }, { 0.25, 1.0 } },
})

hl.animation({
  leaf = "workspaces",
  enabled = true,
  speed = 5,
  bezier = "macOSSpaces",
  style = "slide",
})

-- Adjacent workspaces slide together without an extra separating gap.
hl.config({
  general = { gaps_workspaces = 0 },
  -- Allow fullscreen windows to bypass GPU compositing for lower power draw.
  render = { direct_scanout = 1 },
})

-- Keep window opacity constant when workspace changes move keyboard focus.
-- Override Omarchy's different active/inactive opacity multipliers.
o.window(".*", { opacity = "1 override 1 override 1 override" })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#decoration
-- hl.config({
--   decoration = {
--     -- Use round window corners.
--     rounding = 8,
--
--     -- Dim unfocused windows (0.0 = no dim, 1.0 = fully dimmed).
--     dim_inactive = true,
--     dim_strength = 0.15,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#animations
-- hl.config({
--   animations = {
--     -- Disable all animations.
--     enabled = false,
--   },
-- })

-- https://wiki.hypr.land/Configuring/Basics/Variables/#layout
-- hl.config({
--   layout = {
--     -- Avoid overly wide single-window layouts on wide screens.
--     single_window_aspect_ratio = { 1, 1 },
--   },
-- })

-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
-- hl.config({
--   scrolling = {
--     -- See only one column per screen instead of two.
--     column_width = 0.97,
--   },
-- })

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.
