<div align="center">

# AlfredShell

A clean, Material You desktop shell built with **[Quickshell](https://quickshell.org/)** for **Hyprland**.

![Desktop](assets/screenshots/desktop.jpg)

</div>

---

## Features

- **Two Borderless Bar Styles** — Switch between **Minimal** (attached edge bar with GNOME-style inverted screen corners) and **Islands** (floating Dynamic-Island-style widget pills), positioned at the top or bottom, with optional auto-hide and multi-monitor support.
- **Drag-and-Drop Bar & Layout Editor** — Rearrange widgets across Left / Center / Right zones, configure smart-hide rules, or add your own **Custom Script Widgets**.
- **Tabbed Bar Menu** (click or hover top hotspot):
  - **Dashboard** — Analog & digital clock, today's notes, compact media card, and weather overview.
  - **Control Center** — Wi-Fi management (`nmcli`), Bluetooth pairing (`bluetoothctl`), per-app audio mixer & device switching (`pactl` / `wpctl`), brightness slider, Caffeine (idle inhibit), power profiles, **Game / Presentation / Battery Saver** modes, notification center with DND, and power actions.
  - **Media Player** — Wavy progress bar, album-art aura & dynamic accent extraction, embedded cover art fallback (`ffmpeg`), and **Cava** visualizer.
  - **Calendar & Weather** — Monthly calendar with **optional Jalali (Persian) date support**, per-date notes, and hourly + 5-day forecasts via Open-Meteo (with sunrise/sunset, UV, humidity, wind, pressure, and visibility).
- **Multi-Mode Launcher** — Single fast popup with built-in modes:
  - Applications (default)
  - `w` — Wallpaper picker with smooth `awww` transitions and automatic `matugen` palette regeneration
  - `c` — Clipboard history (text & image previews via `cliphist`)
  - `e` — Emoji picker (auto-typed via `wtype`)
  - `s` / `a` — Region & fullscreen screenshots (with optional `satty` / `swappy` annotation)
  - `! <query>` — File search (`baloosearch6`)
  - `@ <query>` — Web search in your default browser
  - `= <expr>` — Quick calculator (copies result)
- **Live Workspace Overview** — Visual previews of open workspaces with drag-and-drop window movement and special scratchpad support.
- **Settings Window & First-Run Wizard** — Live-updating settings for Appearance & Hyprland Blur (Kawase / Frost / Acrylic / Haze), Bar & Layout, Battery & Power (`hypridle`, power profiles, charge thresholds), Media & Launcher, Notifications & OSD, Weather & Wallpapers, plus a built-in dependency checker, undo, automatic backups, and sanitized config export/import.
- **Polkit Agent & OSD** — Built-in Polkit authentication dialog and volume/mic/brightness/keyboard-layout OSD popups, plus a microphone/screen privacy indicator.

---

## Screenshots

| Dashboard | Control Center |
| :---: | :---: |
| ![Dashboard](assets/screenshots/dashboard.jpg) | ![Control Center](assets/screenshots/control.jpg) |

| Calendar & Weather | Launcher |
| :---: | :---: |
| ![Calendar](assets/screenshots/calendar.jpg) | ![Launcher](assets/screenshots/launcher.jpg) |

| Wallpaper Picker | Settings — Appearance & Blur |
| :---: | :---: |
| ![Wallpapers](assets/screenshots/wallpapers.jpg) | ![Settings Appearance](assets/screenshots/settings.png) |

| Settings — Bar & Layout |
| :---: |
| ![Settings Bar](assets/screenshots/settings-bar.png) |

---

## Requirements

> **Important:** AlfredShell targets **Hyprland 0.57+** with the **Lua config API** (`~/.config/hypr/hyprland.lua` and `hl.dsp.*` dispatchers) and **Quickshell 0.3+**.

### Core
- `quickshell` (0.3+)
- `hyprland` (0.57+, Lua config)
- `wl-clipboard` (`wl-copy`)
- `python3`
- `wireplumber` (`wpctl`) & `libpulse` (`pactl`)

### Optional (detected automatically in Settings → System & Debug)
| Package / Binary | Purpose |
| :--- | :--- |
| `networkmanager` (`nmcli`) | Wi-Fi scanning & saved profiles |
| `bluez-utils` (`bluetoothctl`) | Bluetooth pairing & management |
| `awww` (`awww-daemon`) | Animated wallpaper transitions |
| `matugen` | Dynamic Material You color palettes from wallpaper |
| `cava` | Live audio visualizer |
| `cliphist` | Clipboard history (text & images) |
| `wtype` | Auto-type selected emoji |
| `grim` + `slurp` | Region & fullscreen screenshots |
| `satty` or `swappy` | Screenshot annotation |
| `playerctl` | Media metadata & cover art fallback |
| `ffmpeg` + `python-pillow` | Embedded album art & dominant color extraction |
| `baloo` (`baloosearch6`) | Fast file search in launcher |
| `hypridle` | Idle dim / screen-off daemon |
| `brightnessctl` | Laptop screen brightness |
| `power-profiles-daemon` | Power Saver / Balanced / Performance profiles |

### Fonts
- **Icons (required):** `Material Symbols Rounded` (e.g. `ttf-material-symbols-variable` on Arch)
- **UI (default):** `Google Sans` (falls back cleanly to `Inter`, `Noto Sans`, etc. — configurable in Settings)
- **Persian / Jalali (optional):** `Vazirmatn` (`ttf-vazirmatn`)

---

## Installation

Clone the repository and run `install.sh`:

```bash
git clone https://github.com/alfredafard/alfredshell.git
cd alfredshell
chmod +x install.sh
./install.sh
```

### Installer Options

```text
-y, --yes       Non-interactive mode (accept prompts automatically)
--no-deps       Skip installing system/AUR packages
--link          Symlink repo to ~/.config/quickshell instead of copying
--no-matugen    Skip configuring the Matugen color template
```

- Existing `~/.config/quickshell` directories are automatically backed up to `~/.config/quickshell.bak.<timestamp>`.
- `config.json` is intentionally **not** tracked in Git. On a fresh clone without `config.json`, the **First-Run Wizard** launches automatically so you can pick your city, theme, bar style, and wallpaper directory.

### Manual Matugen Setup (if you used `--no-matugen`)

Copy [`assets/matugen-quickshell.json`](assets/matugen-quickshell.json) to `~/.config/matugen/templates/quickshell.json` and add this block to `~/.config/matugen/config.toml`:

```toml
[templates.quickshell]
input_path = "~/.config/matugen/templates/quickshell.json"
output_path = "~/.config/quickshell/generated/colors.json"
```

---

## Hyprland Configuration (`hyprland.lua`)

Example autostart and keybindings for **Hyprland 0.57+ Lua config**:

```lua
-- Autostart
hl.exec_once("qs")
hl.exec_once("awww-daemon")
hl.exec_once("wl-paste --type text --watch cliphist store")
hl.exec_once("wl-paste --type image --watch cliphist store")

-- AlfredShell Keybinds (adjust modifier/keys to taste)
hl.bind("SUPER + SPACE",  hl.dsp.exec("qs ipc call launcher toggle"))
hl.bind("SUPER + W",      hl.dsp.exec("qs ipc call launcher openWallpapers"))
hl.bind("SUPER + V",      hl.dsp.exec("qs ipc call launcher openClipboard"))
hl.bind("SUPER + PERIOD", hl.dsp.exec("qs ipc call launcher openEmojis"))
hl.bind("SUPER + TAB",    hl.dsp.exec("qs ipc call overview toggle"))
hl.bind("SUPER + COMMA",  hl.dsp.exec("qs ipc call settings toggle"))
hl.bind("SUPER + B",      hl.dsp.exec("qs ipc call barmenu toggle"))
hl.bind("PRINT",          hl.dsp.exec("qs ipc call screenshot captureRegion"))
hl.bind("SHIFT + PRINT",  hl.dsp.exec("qs ipc call screenshot captureFullscreen"))
```

> **Tip:** To enable compositor blur for the bar, islands, menus, OSD, overview, and launcher, go to **Settings → Appearance & Blur → Enable Shell Blur** and click **Add / Update Blur in hyprland.lua**.

---

## IPC Reference

Inspect live targets anytime with `qs ipc show`.

| Target | Functions |
| :--- | :--- |
| `launcher` | `toggle`, `open`, `close`, `openWallpapers`, `openClipboard`, `openEmojis`, `openHelp`, `openMode(mode)` |
| `barmenu` | `toggle`, `open`, `close`, `openTab(tab)`, `openSubPage(page)`, `holdOpen`, `releaseHold` |
| `overview` | `toggle`, `open`, `close` |
| `settings` | `toggle`, `open`, `close`, `openSection(section)`, `openWizard` |
| `screenshot` | `captureRegion`, `captureFullscreen`, `captureDirect`, `captureAnnotate` |
| `caffeine` | `toggle`, `enable`, `disable`, `status` |
| `modes` | `toggleGame`, `togglePresentation`, `toggleBatterySaver` |

---

## Project Structure

```text
alfredshell/
├── shell.qml                 # Shell entry point & IPC handlers
├── Theme.qml                 # Reactive Material You palette, blur & motion tokens
├── Settings.qml              # Compatibility wrapper for ConfigService
├── install.sh                # Installer script (Arch + generic guidance)
├── assets/
│   ├── matugen-quickshell.json
│   └── screenshots/
├── functions/                # Shared UI primitives (Spring, Material, Jalali, Capsule)
├── generated/
│   └── colors.json           # Default fallback palette (updated by matugen)
├── modules/
│   ├── bar/                  # Bar, popups, OSD, Polkit, overview, tabs & widgets
│   ├── launcher/             # Apps, wallpapers, clipboard, emojis & help views
│   └── settings/             # Settings window, layout editor & First-Run Wizard
└── services/                 # Singletons (Config, HyprSync, Media, Network, Power, etc.)
    ├── data/                 # Emoji dataset & calendar notes store
    └── scripts/              # Helper scripts (screenshot, cliphist, album art, colors)
```
