# Flamenco Greeter changelog

## 1.1.2027 · 2027-01-01

- Monthly releases use 1.month.year, starting with 1.1.2027 in January and 1.2.2027 in February.
- Arch, Fedora and Debian use epoch 2 to upgrade from previous versions. Increase the epoch each January so the new year sorts after December.

## 12.2026 · 2026-12-31

- Umbriel now uses each display’s scale from Flamenco Shell after sync.
- Fedora and Arch use month.year versions. Epoch 1 preserves upgrades from 2026.12 and 1.0.0.

## 2026.12 · 2026-12-29

- Versions are now dated, as year.month.
- The login screen can run in Umbriel, Mango and labwc (0.7.2 or newer), as well as niri, Hyprland and Sway. Choose one with `flamenco-greeter enable umbriel`, `mango` or `labwc`. Without a choice, niri, Hyprland and Sway are still preferred when installed. This support is new: Umbriel has been tested without a display, and Mango and labwc have not been run yet.
- `flamenco-greeter doctor` checks the generated Umbriel, Mango and labwc configs.
- Sway and Hyprland `.conf` setups now follow your key repeat delay and rate.
- The Fedora package includes the login widget service, and the service starts on Debian, which has no `/usr/bin/python`.

## 1.0.0rc1-4 · 2026-12-21

- The login screen and Meta+L now share widgets, sizes, positions, clock styles and built-in control visibility. Press and hold the background on either screen to edit. The existing greeter layout takes precedence over earlier per-user lock screen positions.
- The clock sits higher and uses smaller digits and curve rendering for clearer text on HiDPI screens.
- The widget service lets active sessions update the layout while keeping the rest of the greeter cache private. The existing `flamenco-greeter widgets lock` command disables editing on both screens.
- Weather widgets keep their own city and units. Preview mode still uses a temporary layout.

Install with Flamenco Shell 1.0.0rc1-21 or newer. The Arch package starts `flamenco-widgets.socket` automatically. Notes and weather locations are visible before login.
