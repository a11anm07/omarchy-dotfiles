-- Keep only your personal input overrides here. Uncommented settings below
-- replace Omarchy's defaults.

-- Keyboard layout and options.
-- See https://wiki.hypr.land/Configuring/Basics/Variables/#input
 hl.config({
   input = {
     -- Restore normal Caps Lock instead of Omarchy's Compose-key mapping.
     kb_options = "",
--     -- Use multiple keyboard layouts and switch between them with Left Alt + Right Alt.
--     kb_layout = "us,dk,eu",
--     kb_options = "compose:caps,shift:both_capslock_cancel,grp:alts_toggle",
--
--     -- Use a specific keyboard variant if needed (e.g. intl for international keyboards).
--     kb_variant = "intl",
--
--     -- Change speed of keyboard repeat.
--     repeat_rate = 40,
--     repeat_delay = 250,
--
--     -- Start with numlock on by default.
--     numlock_by_default = true,
--
--     -- Increase sensitivity for mouse/trackpad (default: 0).
--     sensitivity = 0.35,
--
--     -- Turn off mouse acceleration (default: adaptive).
     accel_profile = "flat",
--
     touchpad = {
--       -- Use natural (inverse) scrolling.
       natural_scroll = true,
--
--       -- Use two-finger clicks for right-click instead of lower-right corner.
--       clickfinger_behavior = true,
--
--       -- Control the speed of your scrolling.
--       scroll_factor = 0.4,
--
--       -- Enable the touchpad while typing.
--       disable_while_typing = false,
--
--       -- Left-click-and-drag with three fingers.
--       drag_3fg = 1,
     },
   },
 })

-- App-specific touchpad scroll speeds.
-- o.window("(Alacritty|kitty|foot)", { scroll_touchpad = 1.5 })
-- o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })
o.window("^ai\\.storyteller\\.pdfcraft$", { scroll_mouse = 2.0, scroll_touchpad = 2.0 })

-- Enable touchpad gestures for changing workspaces.
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Gestures/
-- macOS-style: the workspace follows your fingers 1:1, a quick flick commits,
-- and letting go early snaps back. One swipe can keep going across several
-- workspaces, one per swipe distance of travel, skipping missing numbers.
-- Like Spaces, it stops at the first and last workspace instead of
-- creating a new empty one.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.config({
  gestures = {
    workspace_swipe_create_new = false,
    workspace_swipe_forever = true,
    -- Off so you can reverse mid-swipe: with swipe_forever the lock re-arms
    -- at every workspace passed and pins any reversal to the last one.
    workspace_swipe_direction_lock = false,
    -- Lighter than the default: less travel for a full swipe (300), commits
    -- past 30% instead of halfway, and a slightly gentler flick (30) counts
    -- as a swipe.
    workspace_swipe_distance = 200,
    workspace_swipe_cancel_ratio = 0.3,
    workspace_swipe_min_speed_to_force = 20,
  },
})

-- Enable touchpad gestures for moving focus (helpful on scrolling layout).
-- hl.gesture({ fingers = 3, direction = "left", action = function() hl.dispatch(hl.dsp.focus({ direction = "l" })) end })
-- hl.gesture({ fingers = 3, direction = "right", action = function() hl.dispatch(hl.dsp.focus({ direction = "r" })) end })
