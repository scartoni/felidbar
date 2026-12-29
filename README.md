# Felidbar

![Felidbar • Material 3 Expressive for Windows](.github/assets/GitHub-Banner.png)

<p align="center">
  <a href="https://github.com/amnweb/yasb"><img alt="YASB 3.0" src="https://img.shields.io/badge/YASB-3.0-b4befe?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://www.microsoft.com/windows/windows-11"><img alt="Windows 11" src="https://img.shields.io/badge/Windows-11-89b4fa?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="https://doc.qt.io/qt-6/qtquick-index.html"><img alt="Qt Quick" src="https://img.shields.io/badge/Qt-Quick-a6e3a1?style=for-the-badge&amp;logo=qt&amp;logoColor=a6e3a1&amp;labelColor=313244"></a>
  <a href="https://m3.material.io/styles/color/dynamic-color/overview"><img alt="Material You" src="https://img.shields.io/badge/Material-You-f5c2e7?style=for-the-badge&amp;labelColor=313244"></a>
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge&amp;labelColor=313244"></a>
</p>

**English** · [Português brasileiro](README.pt-BR.md) · [Install](#install) · [Gallery](#gallery) · [Changelog](changelog.json)

Felidbar brings Material 3 Expressive to [YASB 3](https://github.com/amnweb/yasb). A compact, 38 px top bar with adaptive colors, configurable groups and the controls you use every day.

## Features

- **Appearance:** Classic or Pills, full-width or floating, with adaptive colors and customizable widgets.
- **Control Center:** quick controls, network, Bluetooth, monitors, audio and media; optional Logitech devices. Quick tiles skip unnecessary checks during rapid navigation and keep updating while their page is open.
- **Everyday tools:** weather, calendar, iCal, alarms, timers, notes, tasks, clipboard, Quick Launch and wallpapers.
- **System:** notifications, tray, hardware and network monitoring, update checks and optional Komorebi/WHKD controls.

## Install

> Back up your existing YASB configuration and data first. Felidbar replaces the configuration. Run YASB as a regular Windows user.

**Requirements:** YASB 3, Windows 11, Segoe UI Variable, Material Symbols Rounded and Windows PowerShell. JetBrainsMono NFP is optional.

**GitHub (v2):** [Download the latest ZIP](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip). Extract it, stop YASB, move the old configuration to a safe location, copy the extracted contents to `%USERPROFILE%\.config\yasb\` and start YASB.

**Official catalog (v1):**

```powershell
yasbc addons install scartoni.felidbar
```

Use `yasbc addons update scartoni.felidbar` for catalog-managed updates. The v2 catalog update has not been published yet.

## Gallery

Illustrative previews use sample data. Click an image to open it at full size.

[![Classic and Pills, full-width and floating](.github/assets/01-Make-it-yours.png)](.github/assets/01-Make-it-yours.png)

[![Adaptive colors](.github/assets/02-Adaptive-colors.png)](.github/assets/02-Adaptive-colors.png)

| Control Center | Everyday essentials |
| :---: | :---: |
| [![Control Center](.github/assets/03-Control-Center.png)](.github/assets/03-Control-Center.png) | [![Everyday essentials](.github/assets/04-Everyday-essentials.png)](.github/assets/04-Everyday-essentials.png) |
| **Quick tools** | **Hardware Monitor** |
| [![Quick tools](.github/assets/07-Quick-Tools.png)](.github/assets/07-Quick-Tools.png) | [![Hardware Monitor](.github/assets/05-Hardware-Monitor.png)](.github/assets/05-Hardware-Monitor.png) |

[![Settings and customization](.github/assets/06-Settings-Customization.png)](.github/assets/06-Settings-Customization.png)

<p align="center"><a href=".github/assets/00-Cover.png"><img src=".github/assets/00-Cover.png" alt="Felidbar cover" width="240"></a></p>

## Make it yours

Open **Getting Started** or right-click the bar to access **Settings**. Change themes, layout, widget order, visibility and shortcuts. The top bar supports Classic/Pills and optional floating margins. Choose **Customize** in Control Center to rearrange its quick tiles and audio/media panels.

| Default shortcut | Action |
| --- | --- |
| Alt + Space | Quick Launch |
| Ctrl + Alt + W | Wallpaper gallery |
| Alt + Shift + V | Clipboard history |

<details>
<summary>More usage and layout recovery details</summary>

- The tray has List and five-column Compact modes. Compatible Logitech devices appear when detected. The temperature opens the forecast; the clock opens the calendar.
- **Notes and tasks:** quick notes and task management in a shared panel.

### Applying layout changes

Applying margins, widget order, visibility, screens or update-check settings edits the active `config.yaml`. YASB reloads when file watching is enabled; otherwise reload it manually.

### External widgets

Install the widget in **YASB Addons**, then add its exact ID once to `left`, `center` or `right` under `bars.primary-bar.widgets` in `config.yaml`. For example, add `- amnweb.agenda` alongside the existing entries. Save the file and reload YASB if needed. **Settings → Widgets → Organize** only manages IDs already in the YAML. Use it to preview, reorder or disable them. Removing a missing entry edits the bar list only, not files or widget data.

Previews use the actual QML filenames. External widgets inheriting the theme through `Settings` use YASB's native icon fonts. Felidbar's own widgets, including `local.clipboardhistory`, keep Material Symbols Rounded.

### Recovering a layout after an update

Replacing a configuration may archive external widget folders. **Reinstall the widgets you want and restart YASB before confirming Restore**. On an unchanged factory layout, recovery checks saved IDs individually. Only installed addons with matching files and valid manifests when present can be included. Restore preserves their slots, order and enabled state. Missing addons are not installed or written into the YAML. If you already confirmed without them, reinstall them and add their IDs to `config.yaml`.

Back up your active YAML and DataFolder. Startup does not rewrite the YAML; open Settings and choose **Restore** or **Keep current** when recovery is offered. Closing Settings leaves the decision pending. A saved layout is merged only into an unchanged factory YAML. A recognized legacy layout can be converted to the top while preserving widget order and visibility; review custom bars, repeated IDs and screen lists. External changes are checked before writing.

`Notes`/`Todo` become `NotesAndTasks`; `Clock`/`Weather` become `Day`. Standalone Bluetooth and Displays are now in Control Center; disk and network indicators are in Hardware Monitor. Select your main drive by letter if you previously saved a physical disk ID.

</details>

## Calendar subscriptions

Open the clock → **Calendars** and add a read-only iCal subscription (Google Calendar secret iCal URL, a published Outlook ICS link or a compatible iCloud link). Visible calendars sync at startup and every 15 minutes, even with the popup closed. To sync now, use the refresh button beside **Calendars**. It is disabled during sync and hidden when no calendars are visible.

Recurring events and meeting links are supported; local reminders remain separate. Cached events remain when refresh fails. Complex recurrence/time-zone rules may differ from the provider.

**Privacy:** treat iCal URLs as passwords. Prefer a YASB `.env` variable such as `%WORK_ICAL%`. Direct URLs and cached events are stored locally in plain text. Never share private links or event data in screenshots or issue reports. The separate `amnweb.agenda` addon is optional.

## Integrations and data

- [Matugen](https://github.com/InioX/matugen) for wallpaper-based colors.
- [Komorebi](https://github.com/LGUG2Z/komorebi) for tiling workspaces and layout controls.
- [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) for optional CPU temperature (`http://localhost:8085/data.json`); GPU and disks use YASB's native monitors.

<details>
<summary>Data sources and troubleshooting</summary>

Weather uses Open-Meteo, holidays use [Nager.Date](https://date.nager.at/), lyrics use LRCLIB with the track title and artist, and calendar feeds contact their configured provider. Some Windows controls and protected storage operations use PowerShell; Bluetooth pairing uses a local C# helper.

**Settings → Shortcuts → Keystroke visualizer** integrates [Show Keys by amnweb](https://github.com/amnweb/yasb-addons/tree/main/widgets/amnweb/showkeys) ([MIT](integrations/ShowKeys/LICENSE)). It starts off and remembers your choice across restarts. While enabled, a local PowerShell reader displays shortcuts and special keys without saving or sending keystrokes. Preview works without enabling the reader.

- Missing icons: install Material Symbols Rounded. For DPI clipping, reduce visible widgets or pinned tray icons.
- Missing tray apps: run YASB as a regular user and refresh the tray from its menu. Alt + left-click pins/unpins.
- Back up `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` and the `local.clipboardhistory` data folder before updates or repairs.
- Unexpected closing: [report an issue](https://github.com/scartoni/felidbar/issues/new/choose) with reproducible steps, YASB version and redacted logs.

Long-duration and physical multi-monitor validation are still ongoing.

</details>

## 💜 Credits & inspiration

Created by [scartoni](https://github.com/scartoni), with inspiration from [Catppuccin](https://catppuccin.com/), Material You and [Material 3 Expressive](https://m3.material.io/).

Scartoni maintains Felidbar, with AI-assisted development using OpenCode.

Special thanks to the creators who inspired Felidbar:

- [MrDLingters](https://github.com/MrDLingters) — [Akira](https://github.com/MrDLingters/Akira_YASB), [Shibumi](https://github.com/MrDLingters/Shibumi_YASB), [Okinami](https://github.com/MrDLingters/Okinami_YASB) and [Kirakira](https://github.com/MrDLingters/Kirakira_YASB)
- [SleepyCatHey](https://github.com/SleepyCatHey) — [Ultimate Win11 Setup](https://github.com/SleepyCatHey/Ultimate-Win11-Setup)
- [AshbornXS](https://github.com/AshbornXS) — [Yasbelestia](https://github.com/AshbornXS/yasbelestia)
- [markox92](https://github.com/markox92) — [Orrery](https://github.com/amnweb/yasb-addons/tree/main/configs/markox92/orrery)

Thanks to the developers of [YASB](https://github.com/amnweb/yasb) (original project: [da-rth/yasb](https://github.com/da-rth/yasb)) and the [YASB Addons](https://github.com/amnweb/yasb-addons) community, especially [amnweb](https://github.com/amnweb) and [avodahrwx](https://github.com/avodahrwx), for sharing their work.

- Palette references: [Catppuccin](https://github.com/catppuccin/palette), [Dracula](https://github.com/dracula/dracula-theme), [Nord](https://github.com/nordtheme/nord), [Gruvbox Material](https://github.com/sainnhe/gruvbox-material), [Everforest](https://github.com/sainnhe/everforest) and [Kanagawa](https://github.com/rebelot/kanagawa.nvim).
- Weather: [Open-Meteo](https://open-meteo.com/); lyrics: [LRCLIB](https://lrclib.net/). Segoe UI Variable, Material Symbols Rounded, [Matugen](https://github.com/InioX/matugen), [Komorebi](https://github.com/LGUG2Z/komorebi) and [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) are external, not bundled. Product names and logos belong to their respective owners.

See [LICENSE](LICENSE) for the MIT license and all copyright notices. The component licenses remain alongside their code.
