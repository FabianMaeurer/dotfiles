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

-- >>> lacquer managed block >>>
-- Written by Lacquer. Safe to hand-edit: Lacquer re-reads this block
-- every time it opens, and only ever rewrites what's between the fences.
hl.config({
  decoration = {
    active_opacity = 0.95,
    inactive_opacity = 0.95,
    rounding = 12,
    rounding_power = 2,
  },
})
-- <<< lacquer managed block <<<

-- Opt another application in to Omarchy's standard transparency.
-- Find its class with: hyprctl clients
-- o.transparent_window("my-app")
-- o.transparent_window("my-app", "0.9 0.85") -- Custom active/inactive opacity.

-- Desktop motion. Speeds are in tenths of a second.
hl.curve("orbitSettle", { type = "bezier", points = { { 0.18, 0.88 }, { 0.28, 1.055 } } })
hl.curve("orbitGlide", { type = "bezier", points = { { 0.19, 0.82 }, { 0.23, 1 } } })
hl.curve("orbitExit", { type = "bezier", points = { { 0.42, 0 }, { 0.78, 0.55 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.6, bezier = "orbitSettle", style = "popin 79%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.65, bezier = "orbitExit", style = "popin 84%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.8, bezier = "orbitGlide" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.8, bezier = "orbitGlide" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.65, bezier = "almostLinear" })
hl.animation({ leaf = "border", enabled = true, speed = 2.6, bezier = "orbitGlide" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3.5, bezier = "orbitGlide", style = "slidefade 24%" })

-- Static lavender and peach gradient around the focused window.
hl.config({ general = { col = { active_border = {
  colors = { "rgba(b4adffff)", "rgba(91dfffff)", "rgba(ffceadff)", "rgba(c7a6ffff)" }, angle = 45
} } } })
hl.animation({ leaf = "borderangle", enabled = false })
