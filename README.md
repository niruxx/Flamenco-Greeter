<picture>
  <source media="(prefers-color-scheme: light)" srcset="docs/assets/banner-light.svg">
  <img src="docs/assets/banner-dark.svg" alt="Flamenco Greeter — a Wayland login screen for Flamenco Shell" width="100%">
</picture>

Flamenco Greeter is a Wayland login screen for [Flamenco Shell](https://github.com/niruxx/Flamenco). It runs with greetd and Quickshell. Choose a desktop session, sign in, or press and hold the background to arrange widgets.

Click the username above the password field to choose an account or enter another username. **Session** opens the desktop picker. Hold the eye to reveal the password and release to hide it. Press Enter or click the arrow to sign in.

Click the status indicators to show Bluetooth status and accessibility controls. F6 toggles high contrast. In the widget editor, **Reset position** returns the clock to the center above the login field. The media player appears when a player is available to the greeter.

### Shared login and lock screen widgets

With Flamenco Shell 1.0.0rc1-21 and Greeter 1.0.0rc1-4 or newer, press and hold the background on either screen to edit the same layout. Choose **Done** to return to password entry. The existing greeter layout takes precedence over older per-user lock screen positions. Widget sizes, positions, notes, weather location, clock style and built-in control positions persist across logins. Available media, session controls and live readings depend on the session.

**Everyone who can see the login screen can read the widgets.** Keep private information out of notes. Run `flamenco-greeter widgets lock` to disable editing on both screens or `flamenco-greeter widgets unlock` to allow it again.

The Arch package starts `flamenco-widgets.socket`. For a manual install, run `sudo systemctl daemon-reload` and `sudo systemctl start flamenco-widgets.socket`. The service runs as the greeter and shares only the widget layout with active users. Preview mode uses a temporary copy.

## Screenshots

![Black and purple login screen with session choices, floating power controls and the media player](docs/screenshots/login-dark.png)

<table>
  <tr>
    <td width="50%"><img src="docs/screenshots/widgets.png" alt="Live CPU, GPU, RAM, temperature, network and storage readings beside the login card"></td>
    <td width="50%"><img src="docs/screenshots/widgets-edit.png" alt="Widget editor with Standard, Large and Extra large size options"></td>
  </tr>
  <tr>
    <td align="center">System monitoring widgets</td>
    <td align="center">Widget layout and sizing</td>
  </tr>
</table>

## Install

Install **Flamenco Shell** system-wide, plus **greetd**, **Quickshell**, **Python 3.11+** and one compositor (**niri**, **Hyprland**, **Sway**, **Umbriel**, **Mango** or **labwc** 0.7.2+). The greeter expects the shell files in `/usr/share/flamenco-shell/shell`.

### From a package

Open a terminal in the folder containing the downloaded package and run the command for your distribution.

| Distribution | Command |
| --- | --- |
| Arch Linux | `sudo pacman -U ./flamenco-greeter-*.pkg.tar.zst` |
| Debian | `sudo apt install ./flamenco-greeter_*.deb` |
| Fedora | `sudo dnf install ./flamenco-greeter-*.rpm` |

### From source

With Git and Make installed, run the following commands.

```sh
git clone https://github.com/niruxx/Flamenco-Greeter.git
cd Flamenco-Greeter
sudo make install
sudo systemd-sysusers flamenco-greeter.conf
sudo systemd-tmpfiles --create flamenco-greeter.conf
```

If your shell files are elsewhere, use `sudo make install SHELL_DIR=/path/to/shell` in place of `sudo make install`.

## Run

Preview the greeter in a window before changing your login screen. The preview uses a simulated login, so you can enter a dummy password.

```sh
flamenco-greeter preview
```

To use Flamenco Greeter at startup, run the following command and review the prompt.

```sh
flamenco-greeter enable
```

**Confirming makes greetd your default display manager.** The command backs up any existing greetd configuration and detects your compositor. To choose one explicitly, use `flamenco-greeter enable umbriel`, for example. The names are `niri`, `hyprland`, `sway`, `umbriel`, `mango` and `labwc`. This is only the compositor behind the login screen; you can log in to any installed desktop session from it.

Run `sudo flamenco-greeter doctor` to check the setup. Resolve any errors before rebooting. At the login screen, select your desktop session and enter your password.

To copy your wallpaper, theme and avatar to the login screen, run `flamenco-greeter sync` from your desktop session.
On Umbriel, sync also copies each display’s scale from `~/.config/umbriel/flamenco.toml`. The next login screen uses the last signed-in user’s synced scales. Other display settings stay unchanged.
