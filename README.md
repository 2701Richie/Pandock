# Pond Dock

A configurable desktop dock built with [Quickshell](https://quickshell.org/) for Linux desktops running the **Niri** compositor.

Pond Dock is standalone: it does not require the rest of Pond Shell. It provides pinned and running applications, workspace-aware visibility, multi-monitor support, auto-hide, magnification, a right-click menu, and a separate settings window.

## Quick install

If you already use Niri and have Quickshell installed, open a terminal and paste:

```bash
curl -fsSL https://raw.githubusercontent.com/2701Richie/Pandock/7c339bad0ff0c41bfe552031a8e58356aa343023/install.sh | bash
```

The installer downloads Pond Dock into `~/.local/share/pond-dock`, creates its Quickshell config link and adds **Pond Dock** to your application launcher. Existing files are backed up before replacement. Your personal settings and Niri configuration are not overwritten.

## Requirements

- Linux with the Niri compositor
- Quickshell 0.3.2 or newer
- Qt 6.8 or newer (matching the Quickshell build)
- `curl` and `tar` for the one-line installer
- A freedesktop application menu (`.desktop` entries) and installed icon theme
- `niri` command available in `PATH`

Install Quickshell using the instructions for your distribution: https://quickshell.org/

## Launch and settings

Launch **Pond Dock** from your application menu, or run:

```sh
qs -c pond-dock
```

Open settings directly:

```sh
qs -c pond-dock ipc call dock-settings open
```

## Configuration and privacy

Pond Dock keeps personal settings on the user's own computer, outside the Git repository:

- `$XDG_CONFIG_HOME/pond-dock/dock.json` (normally `~/.config/pond-dock/dock.json`)
- `$XDG_CONFIG_HOME/pond-dock/theme.json` (normally `~/.config/pond-dock/theme.json`)

These files contain personal dock preferences and are not part of the project source, installer, or GitHub repository. The repository's `.gitignore` also excludes these settings files, local configuration, environment files, logs, caches, and backups as an additional safeguard. Do not commit personal settings or secrets.

The installer does not modify Niri configuration. Start Pond Dock in your Niri session using your preferred autostart method. An example is provided in `docs/niri-autostart.kdl`. Do not run the standalone dock alongside another dock instance unless you intend to see both.

## Uninstall

```bash
bash ~/.local/share/pond-dock/uninstall.sh
```

This removes Pond Dock's installed files, Quickshell config link, and launcher while keeping personal settings. To also delete settings:

```bash
bash ~/.local/share/pond-dock/uninstall.sh --purge
```

## Current scope

The first standalone release targets Niri. Support for other compositors would require a separate window-tracking and activation backend.