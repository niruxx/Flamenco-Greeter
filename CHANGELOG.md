# Flamenco Greeter changelog

## 1.0.0rc1-4 · 2026-12-21

- The login screen and Meta+L now share widgets, sizes, positions, clock styles and built-in control visibility. Press and hold the background on either screen to edit. The existing greeter layout takes precedence over earlier per-user lock screen positions.
- The clock sits higher and uses smaller digits and curve rendering for clearer text on HiDPI screens.
- The widget service lets active sessions update the layout while keeping the rest of the greeter cache private. The existing `flamenco-greeter widgets lock` command disables editing on both screens.
- Weather widgets keep their own city and units. Preview mode still uses a temporary layout.

Install with Flamenco Shell 1.0.0rc1-21 or newer. The Arch package starts `flamenco-widgets.socket` automatically. Notes and weather locations are visible before login.
