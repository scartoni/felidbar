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

- Choose **Classic or Pills**, full-width or floating, and adapt the colors to a palette, Windows or your wallpaper.
- **Control Center:** network, Bluetooth, energy, monitors, accessibility, audio controls and a mini player. Reorder up to ten quick tiles; compatible Logitech devices appear when detected.
- **Calendar and weather:** forecast, holidays, local reminders, alarms, timers and read-only iCal subscriptions.
- **Productivity:** Quick Launch, notes and tasks, clipboard history, wallpaper gallery and media controls.
- **System:** CPU, GPU, RAM, disks, network history, notifications, system tray, Windows Update and Winget/Scoop. Update installation remains a user action.
- **Komorebi:** workspace indicators, active layout controls and WHKD shortcuts when configured.

## Install

> **Felidbar replaces your YASB configuration.** Back up your existing configuration and personal data first. Run YASB as a regular Windows user.

Requirements: YASB 3 (not YASB 2), Windows 11, Segoe UI Variable, Material Symbols Rounded and Windows PowerShell. The cat uses JetBrainsMono NFP when available, with a vector fallback.

### Official catalog

```powershell
yasbc addons install scartoni.felidbar
```

This installs the latest approved catalog version. GitHub v2 includes the newer changes; until v2 is available in the catalog, use the manual installation below to try it.

<details>
<summary>Install from GitHub or update a manual installation</summary>

Download the [main branch ZIP](https://github.com/scartoni/felidbar/archive/refs/heads/main.zip), extract it, stop YASB and move the old configuration to a safe location. Copy the contents of the extracted folder into `%USERPROFILE%\.config\yasb\` with `config.yaml` at the root. Start YASB again. Keep the backup until you have checked the new configuration.

</details>

For a catalog-managed installation, back up your active YAML and run:

```powershell
yasbc addons update scartoni.felidbar
```

Restart YASB and check your [layout recovery options](#recovering-a-layout-after-an-update). For a manual installation, repeat the manual steps.

## Gallery

Illustrative previews use sample data, colors and hardware readings. Actual content depends on your configuration.

![Control Center, customization and audio mixer](.github/assets/03-Control-Center.png)
![Notes, expandable tasks, calendar and forecast](.github/assets/04-Everyday-essentials.png)
![Notifications, system updates, tray and Komorebi](.github/assets/07-Quick-Tools.png)
![Hardware Overview, CPU, GPU, Memory and Network](.github/assets/05-Hardware-Monitor.png)

<details>
<summary>Appearance, formats and adaptive colors</summary>

![Classic and Pills — full-width and floating](.github/assets/01-Make-it-yours.png)
![Adaptive colors and appearance settings](.github/assets/02-Adaptive-colors.png)

</details>

<details>
<summary>Widget organization and shortcuts</summary>

![Settings, widget organization and shortcuts](.github/assets/06-Settings-Customization.png)

</details>

<details>
<summary>Cover artwork</summary>

![Felidbar cover](.github/assets/00-Cover.png)

</details>

## Make it yours

New profiles start in English with Catppuccin Mocha, Lavender accents and a top bar in Pills mode. Use **Getting Started** to configure the bar. Right-click an empty area to reopen the guide or access Settings.

| Settings | What to customize |
| --- | --- |
| Appearance | Colors, popup styling and wallpaper folders (initially `~/Pictures`) |
| Bar layout | Classic or Pills, floating margins and bar surface |
| Widgets | Organize or hide widgets, group neighbors, set labels and options |
| Shortcuts | Global shortcuts and the screen where launchers open |
| General and system | Language, screens and update notifications |

Choose **Customize** in Control Center to move or hide quick tiles and audio/media panels. Logitech is shown only when the native monitor detects supported devices. The tray offers List and Compact modes, with a five-column compact grid.

To show the optional Quick Launch icon or hardware indicators, use **Settings → Widgets → Options** or **Organize**. Click the temperature to view the forecast or the clock to open the calendar; select **View forecast** to switch views. Tasks with truncated text can expand. The media panel offers synced lyrics when available, and repeat/shuffle when supported by the player.

| Default shortcut | Action |
| --- | --- |
| Alt + Space | Quick Launch |
| Ctrl + Alt + W | Wallpaper gallery |
| Alt + Shift + V | Clipboard history |

Change shortcut conflicts under **Settings → Shortcuts**.

### Applying layout changes

Applying margins, widget order, visibility, screens or update-check settings edits the active `config.yaml`. With file watching enabled, YASB reloads the bars. Otherwise reload YASB after saving. The current design is top-only; older side/bottom configurations need to be migrated.

### Recovering a layout after an update

- Back up your active YAML and the relevant DataFolder before updating, especially if you use a custom config or multiple bars.
- With the unchanged shipped YAML, saved layouts can be merged with the new defaults. The applied layout lives in `layout.json`. Custom YAML should be backed up and reviewed separately.
- Older standalone Bluetooth and Displays are now integrated into Control Center; drives and network belong to Hardware Monitor. Combined widgets are `NotesAndTasks` and `Day` in the public configuration. Keep public IDs and any intentionally customized entries when migrating. If you edit by hand, review the new default YAML before changing your saved configuration.

## Calendar subscriptions

Open the clock and select **Calendars**. Add a name and an iCal subscription link (HTTPS/webcal). Google Calendar uses its private iCal address; Outlook uses the published ICS link; iCloud requires a shared calendar URL with suitable permissions. A website/sign-in URL is not an iCal link.

Subscriptions are read-only. Select marked dates to see events in local time, including common recurrences. **Join** opens supported Google Meet, Teams, Zoom or Webex links. Local reminders stay separate. Reopen the calendar, hover the clock or select refresh to check for updates. Cached events remain available when a refresh fails. Complex recurrence/time-zone rules can differ from the provider.

**Privacy:** treat subscription URLs like passwords. Prefer a private YASB `.env` variable, such as `%WORK_ICAL%`. Direct URLs and event caches are stored locally in plain text under the Felidbar DataFolder; never include them in public screenshots or bug reports.

The separate `amnweb.agenda` addon is optional. If installed, use its exact ID in `config.yaml`.

## Integrations and data

| Optional integration | What it adds |
| --- | --- |
| [Matugen](https://github.com/InioX/matugen) | Wallpaper-based Material You colors |
| [Komorebi](https://github.com/LGUG2Z/komorebi) | Tiling layouts and workspace controls |
| [LibreHardwareMonitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) | Additional sensor readings from its local HTTP server |

Weather uses Open-Meteo for the selected location; national holidays use [Nager.Date](https://date.nager.at/) for the Windows regional country and year. Cached holidays remain usable offline. Lyrics queries use LRCLIB with track details when opened. Calendar feeds retrieve events from the configured provider. Some Windows controls and protected local storage operations use PowerShell; Bluetooth pairing uses a local C# helper.

**Settings → Shortcuts → Keystroke visualizer** integrates [Show Keys by amnweb](https://github.com/amnweb/yasb-addons/tree/main/widgets/amnweb/showkeys) ([MIT](integrations/ShowKeys/LICENSE)). It starts off and remembers your choice across restarts. While enabled, a local PowerShell reader displays shortcuts and special keys without saving or sending keystrokes. Preview works without enabling the reader.

## Troubleshooting

- **Missing icons:** install Material Symbols Rounded and restart YASB. For high DPI clipping, reduce visible widgets or pinned tray icons.
- **Missing tray icons:** run YASB as a regular user, open the tray or right-click its arrow and select Refresh tray. Use the configured pin modifier to move app icons between the bar and the popup.
- **Layout did not change:** check file watching and review [applying layout changes](#applying-layout-changes).
- **Data:** back up `%LOCALAPPDATA%\YASB\data\scartoni.felidbar\` and the clipboard widget's `local.clipboardhistory` folder before repairing or updating.
- **Unexpected closing:** [report an issue](https://github.com/scartoni/felidbar/issues/new/choose) with the YASB version, reproducible steps and redacted log lines. Do not include private paths, tokens, calendar URLs, personal notifications or event data.

Physical multi-monitor and long-duration validation are still ongoing.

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
