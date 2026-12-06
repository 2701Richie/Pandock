# Pond Dock

A configurable desktop dock built with [Quickshell](https://quickshell.org/) for Linux desktops running the **Niri** compositor.

Pond Dock is standalone: it does not require the rest of Pond Shell. It provides pinned and running applications, Niri event-stream tracking, workspace-aware visibility, per-monitor dock instances, auto-hide, hover effects, app groups, a right-click app menu, and a separate searchable settings window.

## Features

- **Application dock:** pinned apps, running-only apps, app matching, focus indicators, and multiple-window counts; reorder pins by dragging them in settings or using the move controls.
- **Window actions:** click to focus/cycle windows; scroll over an app to cycle its windows; right-click to pin/unpin, close its windows, or open settings.
- **App organization:** create named app groups from pinned apps, open them as compact popups, rename them, and remove them. Removing a group restores its apps to the pinned list.
- **Niri integration:** live window/workspace events, workspace filtering, fullscreen hiding, and separate dock instances on connected outputs.
- **Auto-hide:** configurable reveal and hide delays, edge reveal, and menu-aware visibility.
- **Appearance:** adjustable icon size, spacing, opacity, corner radius, theme/solid background, lift/zoom/glow hover effects, labels, window-count badges, and reduced/off animation modes.
- **Settings:** searchable categories, a live preview, local appearance presets, JSON appearance import/export, and restore-defaults control.
- **IPC:** open settings with `dock-settings open`; control visibility with `dock-control show`, `dock-control hide`, or `dock-control toggle`; inspect state with `dock-control status`.

## Niri-specific limitations

Some ideas from docks built for other compositors cannot be implemented reliably with the current Niri window data exposed to this dock:

- **Overlap-aware auto-hide:** the Niri window event data available here does not provide a reliable output-space rectangle for every window, so Pond Dock uses edge auto-hide and fullscreen hiding rather than guessing whether a window overlaps the dock.
- **Minimized-window tiles / minimize-on-click:** Niri does not expose a general minimize action in the interface used by this project.
- **Live window thumbnails:** the current dock does not have a reliable per-window preview stream to display.
- **Notification badges and removable-drive tiles:** these need additional notification and device-monitoring integrations; they are not represented as implemented features.

These are intentionally not simulated with inaccurate state. They can be revisited if the Niri/Quickshell APIs or a robust integration become available.

## Roadmap coverage

- **Phase 1 — Dock behavior:** implemented edge auto-hide with adjustable delays, fullscreen hiding, focus/running indicators, window counts, and wheel-based window cycling. Reliable overlap detection and minimized-window tiles remain blocked by the current Niri interface.
- **Phase 2 — Organization:** implemented named app groups with a popup grid, group editing, app context actions, and drag-to-reorder pins in settings. These are app groups, not filesystem folder browsers.
- **Phase 3 — Settings:** implemented searchable categories, a live preview, local presets, JSON appearance import/export, and reset-to-defaults.
- **Phase 4 — Appearance:** implemented lift/zoom/glow hover effects, labels, opacity, corner radius, background styles, and reduced/off motion. Liquid-glass blur and animated gradients are not included.
- **Phase 5 — Integrations:** implemented per-output dock instances, primary/all-monitor visibility, workspace filtering, and IPC controls. Multi-monitor behavior still needs testing on a multi-display setup; notification badges, task-progress badges, and removable-drive tiles remain future integrations.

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

Available IPC controls:

```sh
qs -c pond-dock ipc call dock-control show
qs -c pond-dock ipc call dock-control hide
qs -c pond-dock ipc call dock-control toggle
qs -c pond-dock ipc call dock-control status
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
