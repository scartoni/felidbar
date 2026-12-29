pragma Singleton

import QtQuick
import Yasb
import "../../i18n/Translations.js" as Translations
import "../../integrations/MaterialYou" as MaterialYou
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: store

    readonly property string preferencePath: Addon.Storage.file("appearance.json")
    readonly property string legacyAppearancePath: "%LOCALAPPDATA%/YASB/appearance.json"
    readonly property string legacyPreferencePath: "%LOCALAPPDATA%/YASB/color-scheme.txt"
    readonly property string defaultWallpaperFolder: FileStore.resolve("~/Pictures")
    readonly property int maxPopupRadius: 40
    // Official accent order from catppuccin/palette (palette.json).
    readonly property var catppuccinNames: ["Rosewater", "Flamingo", "Pink", "Mauve", "Red", "Maroon", "Peach",
        "Yellow", "Green", "Teal", "Sky", "Sapphire", "Blue", "Lavender"]
    readonly property var catppuccinColors: ({
        "mocha-standard": ["#f5e0dc", "#f2cdcd", "#f5c2e7", "#cba6f7", "#f38ba8", "#eba0ac", "#fab387",
            "#f9e2af", "#a6e3a1", "#94e2d5", "#89dceb", "#74c7ec", "#89b4fa", "#b4befe"],
        macchiato: ["#f4dbd6", "#f0c6c6", "#f5bde6", "#c6a0f6", "#ed8796", "#ee99a0", "#f5a97f",
            "#eed49f", "#a6da95", "#8bd5ca", "#91d7e3", "#7dc4e4", "#8aadf4", "#b7bdf8"],
        frappe: ["#f2d5cf", "#eebebe", "#f4b8e4", "#ca9ee6", "#e78284", "#ea999c", "#ef9f76",
            "#e5c890", "#a6d189", "#81c8be", "#99d1db", "#85c1dc", "#8caaee", "#babbf1"],
        latte: ["#dc8a78", "#dd7878", "#ea76cb", "#8839ef", "#d20f39", "#e64553", "#fe640b",
            "#df8e1d", "#40a02b", "#179299", "#04a5e5", "#209fb5", "#1e66f5", "#7287fd"]
    })
    readonly property var accents: {
        const palettes = {
            // dracula/dracula-theme, README color palette.
            dracula: { Cyan: "#8be9fd", Green: "#50fa7b", Orange: "#ffb86c", Pink: "#ff79c6",
                Purple: "#bd93f9", Red: "#ff5555", Yellow: "#f1fa8c" },
            // folke/tokyonight.nvim: Night inherits Storm's foreground colors.
            "tokyo-night": { Blue: "#7aa2f7", Cyan: "#7dcfff", Green: "#9ece6a", Magenta: "#bb9af7",
                Orange: "#ff9e64", Purple: "#9d7cd8", Red: "#f7768e", Teal: "#1abc9c", Yellow: "#e0af68" },
            // nordtheme/nord, src/nord.css.
            nord: { "Frost · Nord7": "#8fbcbb", "Frost · Nord8": "#88c0d0", "Frost · Nord9": "#81a1c1",
                "Frost · Nord10": "#5e81ac", "Aurora · Nord11": "#bf616a", "Aurora · Nord12": "#d08770",
                "Aurora · Nord13": "#ebcb8b", "Aurora · Nord14": "#a3be8c", "Aurora · Nord15": "#b48ead" },
            // morhetz/gruvbox, colors/gruvbox.vim (bright_*).
            gruvbox: { Red: "#fb4934", Green: "#b8bb26", Yellow: "#fabd2f", Blue: "#83a598",
                Purple: "#d3869b", Aqua: "#8ec07c", Orange: "#fe8019" }
        }
        for (const key of Object.keys(catppuccinColors)) {
            palettes[key] = {}
            catppuccinNames.forEach((name, i) => palettes[key][name] = catppuccinColors[key][i])
        }
        return palettes
    }
    property var accentPreview: null

    function headerActionFill(theme: var, active: bool): color {
        if (active)
            return theme.colors.controlHover
        const card = Qt.tint(theme.popup.background, Qt.alpha(theme.colors.accent, 0.09))
        return Qt.tint(card, Qt.alpha(theme.colors.accent, 0.13))
    }

    function accentName(scheme) {
        if (catppuccinColors[scheme.key])
            return options.catppuccinAccents[scheme.key]
        const palette = accents[scheme.key]
        return options.schemeAccents[scheme.key] ?? (palette
            ? Object.keys(palette).find(name => palette[name] === scheme.accent) : "")
    }

    function withAccent(scheme, name = accentName(scheme)) {
        const color = accents[scheme.key]?.[name]
        return color ? Object.assign({}, scheme, { accent: color }) : scheme
    }

    readonly property var mocha: ({
        key: "mocha-standard", name: "Mocha",
        base: "#1e1e2e", mantle: "#181825", crust: "#11111b",
        surface0: "#313244", surface1: "#45475a", surface2: "#585b70",
        text: "#cdd6f4", subtext: "#bac2de", onAccent: "#1e1e2e",
        accent: "#cba6f7", green: "#a6e3a1", yellow: "#f9e2af", red: "#f38ba8",
        blue: "#89b4fa", sky: "#89dceb", mauve: "#cba6f7"
    })
    readonly property var schemes: [
        mocha,
        {
            key: "macchiato", name: "Macchiato",
            base: "#24273a", mantle: "#1e2030", crust: "#181926",
            surface0: "#363a4f", surface1: "#494d64", surface2: "#5b6078",
            text: "#cad3f5", subtext: "#b8c0e0", onAccent: "#24273a",
            accent: "#c6a0f6", green: "#a6da95", yellow: "#eed49f", red: "#ed8796",
            blue: "#8aadf4", sky: "#91d7e3", mauve: "#c6a0f6"
        },
        {
            key: "frappe", name: "Frappé",
            base: "#303446", mantle: "#292c3c", crust: "#232634",
            surface0: "#414559", surface1: "#51576d", surface2: "#626880",
            text: "#c6d0f5", subtext: "#b5bfe2", onAccent: "#232634",
            accent: "#ca9ee6", green: "#a6d189", yellow: "#e5c890", red: "#e78284",
            blue: "#8caaee", sky: "#99d1db", mauve: "#ca9ee6"
        },
        {
            key: "latte", name: "Latte", lightOnly: true,
            base: "#eff1f5", mantle: "#e6e9ef", crust: "#dce0e8",
            surface0: "#ccd0da", surface1: "#bcc0cc", surface2: "#acb0be",
            text: "#4c4f69", subtext: "#5c5f77", onAccent: "#ffffff",
            accent: "#8839ef", green: "#40a02b", yellow: "#df8e1d", red: "#d20f39",
            blue: "#1e66f5", sky: "#04a5e5", mauve: "#8839ef"
        },
        // Orrery by markox92, from configs/markox92/orrery/1/widgets/OrreryHub/OrreryStore.qml.
        orrery("brass", "Brass",
            { bg: "#12131A", text: "#ECE6DA", accent: "#E8B86D", border: "#272938", barBorder: "#2C2F40", menu: "#1A1C25", success: "#9ED3A6", warning: "#F2CF7E", critical: "#F28B82" },
            { bg: "#F4EFE6", text: "#1F1D24", accent: "#A8701F", border: "#DDD3C2", barBorder: "#D8CDBA", menu: "#FBF7F0", success: "#3E7D4A", warning: "#93650A", critical: "#B5382C" }),
        orrery("nebula", "Nebula",
            { bg: "#15121F", text: "#E9E4FA", accent: "#B7A1FF", border: "#2A2540", barBorder: "#322C4B", menu: "#1C1829", success: "#8FD6B4", warning: "#F4D58A", critical: "#FF8FA3" },
            { bg: "#F3F0FA", text: "#211C33", accent: "#6A4BD6", border: "#DCD5EE", barBorder: "#D3CBE8", menu: "#FAF8FE", success: "#2F7F5B", warning: "#8A6410", critical: "#B83A55" }),
        orrery("tide", "Tide",
            { bg: "#0E1719", text: "#DCEFEC", accent: "#5FD3C3", border: "#1F3134", barBorder: "#24393C", menu: "#132023", success: "#9BD88C", warning: "#F0D27A", critical: "#F59289" },
            { bg: "#EDF5F3", text: "#14262A", accent: "#11806F", border: "#CFE2DE", barBorder: "#C4DAD5", menu: "#F7FBFA", success: "#3A7D2F", warning: "#8C6A0E", critical: "#B23F33" }),
        orrery("ember", "Ember",
            { bg: "#171110", text: "#F3E6DE", accent: "#FF8D5C", border: "#33231F", barBorder: "#3B2925", menu: "#201715", success: "#A9D38F", warning: "#F6CC6E", critical: "#FF7F86" },
            { bg: "#FBF1EA", text: "#2A1A15", accent: "#C24E22", border: "#EBD6C9", barBorder: "#E3CBBC", menu: "#FFF8F3", success: "#4D7A2E", warning: "#956209", critical: "#B32D3A" }),
        orrery("moss", "Moss",
            { bg: "#111510", text: "#E3EBDC", accent: "#AAD46C", border: "#232B20", barBorder: "#2A3326", menu: "#171C15", success: "#7FD3B0", warning: "#EBD27A", critical: "#F0907E" },
            { bg: "#F0F3EA", text: "#1B2216", accent: "#557F18", border: "#D6DFCA", barBorder: "#CBD6BC", menu: "#F8FAF4", success: "#2C7A5B", warning: "#8A6A0A", critical: "#AF3F2C" }),
        orrery("rose", "Rose",
            { bg: "#181216", text: "#F2E4EC", accent: "#F4A6C8", border: "#33252D", barBorder: "#3B2B34", menu: "#21181D", success: "#9FD4AE", warning: "#F2D08A", critical: "#FF8C8C" },
            { bg: "#FBF0F4", text: "#2A1820", accent: "#C2457E", border: "#EDD5DF", barBorder: "#E5C9D5", menu: "#FFF8FA", success: "#3B7D4F", warning: "#8E650C", critical: "#B8323A" }),
        orrery("cobalt", "Cobalt",
            { bg: "#0E121C", text: "#E2E8F6", accent: "#6FA4FF", border: "#1F2740", barBorder: "#25304C", menu: "#141A28", success: "#8FD8A8", warning: "#F0D27E", critical: "#FF8E99" },
            { bg: "#EEF2FA", text: "#141B2C", accent: "#2C5FD0", border: "#D2DBEE", barBorder: "#C6D1E9", menu: "#F8FAFE", success: "#2E7A4C", warning: "#8A660C", critical: "#B53442" }),
        orrery("graphite", "Graphite",
            { bg: "#121212", text: "#EAEAEA", accent: "#D9D9D9", border: "#2A2A2A", barBorder: "#323232", menu: "#1A1A1A", success: "#A5D6A7", warning: "#E9D18A", critical: "#F19A9A" },
            { bg: "#F4F4F4", text: "#1C1C1C", accent: "#3A3A3A", border: "#DCDCDC", barBorder: "#D0D0D0", menu: "#FBFBFB", success: "#3A7A45", warning: "#85660F", critical: "#B23A3A" }),
        orrery("frost", "Frost",
            { bg: "#101216", text: "#E7EAF0", accent: "#9DB7E5", border: "#242833", barBorder: "#2B303C", menu: "#171A20", success: "#9BD2A9", warning: "#EED38A", critical: "#F2949A" },
            { bg: "#F2F4F7", text: "#1A1E26", accent: "#3F61A0", border: "#D9DEE7", barBorder: "#CFD5E0", menu: "#FBFCFD", success: "#327A4A", warning: "#86680E", critical: "#B23A45" }),
        {
            key: "dracula", name: "Dracula",
            base: "#282a36", mantle: "#21222c", crust: "#191a21",
            surface0: "#343746", surface1: "#44475a", surface2: "#6272a4",
            text: "#f8f8f2", subtext: "#d6d6cd", onAccent: "#282a36",
            accent: "#bd93f9", green: "#50fa7b", yellow: "#f1fa8c", red: "#ff5555",
            blue: "#8be9fd", sky: "#8be9fd", mauve: "#ff79c6"
        },
        {
            key: "tokyo-night", name: "Tokyo Night",
            base: "#1a1b26", mantle: "#16161e", crust: "#15161e",
            surface0: "#24283b", surface1: "#292e42", surface2: "#414868",
            text: "#c0caf5", subtext: "#a9b1d6", onAccent: "#1a1b26",
            accent: "#7aa2f7", green: "#9ece6a", yellow: "#e0af68", red: "#f7768e",
            blue: "#7aa2f7", sky: "#7dcfff", mauve: "#bb9af7"
        },
        {
            key: "nord", name: "Nord",
            base: "#2e3440", mantle: "#292e39", crust: "#242933",
            surface0: "#3b4252", surface1: "#434c5e", surface2: "#4c566a",
            text: "#eceff4", subtext: "#d8dee9", onAccent: "#2e3440",
            accent: "#88c0d0", green: "#a3be8c", yellow: "#ebcb8b", red: "#bf616a",
            blue: "#81a1c1", sky: "#8fbcbb", mauve: "#b48ead"
        },
        {
            key: "gruvbox", name: "Gruvbox",
            base: "#282828", mantle: "#1d2021", crust: "#1d2021",
            surface0: "#3c3836", surface1: "#504945", surface2: "#665c54",
            text: "#ebdbb2", subtext: "#d5c4a1", onAccent: "#282828",
            accent: "#fabd2f", green: "#b8bb26", yellow: "#fabd2f", red: "#fb4934",
            blue: "#83a598", sky: "#8ec07c", mauve: "#d3869b"
        },
        {
            key: "gruvbox-material-soft", name: "Gruvbox Material Dark Soft",
            base: "#32302f", mantle: "#252423", crust: "#252423",
            surface0: "#45403d", surface1: "#3c3836", surface2: "#5a524c", hover: "#5a524c",
            text: "#ddc7a1", subtext: "#928374", onAccent: "#32302f",
            accent: "#ddc7a1", green: "#ddc7a1", yellow: "#ddc7a1", red: "#ea6962",
            blue: "#ddc7a1", sky: "#ddc7a1", mauve: "#ddc7a1"
        },
        {
            key: "your-lie-in-april", name: "Your Lie In April",
            base: "#223343", mantle: "#314d6b", crust: "#223343",
            surface0: "#314d6b", surface1: "#314d6b", surface2: "#657c9f", hover: "#657c9f",
            text: "#b7c2e9", subtext: "#a5adcb", onAccent: "#b7c2e9",
            accent: "#657c9f", green: "#a9abc0", yellow: "#b7c2e9", red: "#7b7193",
            blue: "#657c9f", sky: "#657c9f", mauve: "#657c9f"
        },
        {
            key: "frieren", name: "Sousou no Frieren", lightOnly: true,
            base: "#d4ddd0", mantle: "#e3eadf", crust: "#e3eadf",
            surface0: "#a1b99c", surface1: "#a1b99c", surface2: "#6d9471", hover: "#6d9471",
            text: "#1d2837", subtext: "#2b4e55", onAccent: "#e3eadf",
            accent: "#6d9471", green: "#6d9471", yellow: "#2b4e55", red: "#6b8276",
            blue: "#6d9471", sky: "#6d9471", mauve: "#6d9471"
        },
        {
            key: "everforest-dark", name: "Everforest Dark",
            base: "#2e383c", mantle: "#272e33", crust: "#272e33",
            surface0: "#374145", surface1: "#374145", surface2: "#414b50", hover: "#414b50",
            text: "#d3c6aa", subtext: "#859289", onAccent: "#2e383c",
            accent: "#d3c6aa", green: "#d3c6aa", yellow: "#d3c6aa", red: "#e59875",
            blue: "#d3c6aa", sky: "#d3c6aa", mauve: "#d3c6aa"
        },
        {
            key: "everforest-soft", name: "Everforest Dark Soft",
            base: "#48584e", mantle: "#5d6b66", crust: "#48584e",
            surface0: "#5d6b66", surface1: "#5d6b66", surface2: "#7a8478", hover: "#7a8478",
            text: "#d3c6aa", subtext: "#9aa79d", onAccent: "#48584e",
            accent: "#d3c6aa", green: "#d3c6aa", yellow: "#d3c6aa", red: "#e59875",
            blue: "#d3c6aa", sky: "#d3c6aa", mauve: "#d3c6aa"
        },
        {
            key: "monochrome", name: "Monochrome",
            base: "#18181b", mantle: "#3f3f42", crust: "#18181b",
            surface0: "#3f3f42", surface1: "#3f3f42", surface2: "#7a7c7d", hover: "#7a7c7d",
            text: "#e5e7eb", subtext: "#b2b2b2", onAccent: "#18181b",
            accent: "#b2b2b2", green: "#b2b2b2", yellow: "#e5e7eb", red: "#e5e7eb",
            blue: "#b2b2b2", sky: "#b2b2b2", mauve: "#b2b2b2",
            light: {
                key: "monochrome", name: "Monochrome",
                base: "#e5e7eb", mantle: "#a4a4a4", crust: "#e5e7eb",
                surface0: "#a4a4a4", surface1: "#a4a4a4", surface2: "#919090", hover: "#919090",
                text: "#18181b", subtext: "#4b565c", onAccent: "#e5e7eb",
                accent: "#2f2f36", green: "#2f2f36", yellow: "#18181b", red: "#18181b",
                blue: "#2f2f36", sky: "#2f2f36", mauve: "#2f2f36"
            }
        },
        {
            key: "kanagawa", name: "Kanagawa",
            base: "#1f1f28", mantle: "#090618", crust: "#090618",
            surface0: "#090618", surface1: "#c0a36e", surface2: "#727169", hover: "#76946a",
            text: "#dcd7ba", subtext: "#c8c093", onAccent: "#1f1f28",
            accent: "#c8c093", green: "#76946a", yellow: "#c0a36e", red: "#c34043",
            blue: "#c8c093", sky: "#c8c093", mauve: "#c8c093"
        }
    ]

    readonly property var materialYouStyles: [
        { key: "scheme-smart", label: "appearance.materialYouSmart" },
        { key: "scheme-tonal-spot", label: "appearance.materialYouTonal" },
        { key: "scheme-vibrant", label: "appearance.materialYouVibrant" },
        { key: "scheme-expressive", label: "appearance.materialYouExpressive" },
        { key: "scheme-fidelity", label: "appearance.materialYouFidelity" },
        { key: "scheme-monochrome", label: "appearance.materialYouMonochrome" }
    ]
    readonly property list<int> wallpaperIntervals: [1, 3, 5, 15, 30, 60]
    readonly property list<string> wallpaperTransitions: [
        "", "circle_top", "circle", "diamond", "split", "zoom", "hyperspeed", "sweep", "drops", "dive", "transform"
    ]
    readonly property var notificationPreviewDurations: [
        { timeout: 0, label: "appearance.notificationPreviewOff" },
        { timeout: 4000, label: "appearance.notificationPreviewShort" },
        { timeout: 8000, label: "appearance.notificationPreviewNormal" },
        { timeout: 10000, label: "appearance.notificationPreviewLong" }
    ]
    readonly property var shortcutDefaults: ({
        launcher: "alt+space", gallery: "ctrl+alt+w", clipboard: "alt+shift+v", showKeys: "", panelScreen: "primary"
    })
    property Item shortcutCapture: null
    readonly property var initialOptions: FileStore.exists(legacyPreferencePath) ? {} : ({
        language: "en", barFormat: "pills", barOutline: true, popupOutline: true, popupRadius: 11
    })
    property var options: loadOptions(readOptions(preferencePath) ?? readOptions(legacyAppearancePath) ?? initialOptions)
    readonly property real floatingBarRadius: options.floatingBarRadius ?? (options.barFormat === "pills" ? 12 : 8)
    property bool saveFailed: false
    property bool writable: false
    property var diskOptions: ({})
    property var diskText: null
    readonly property var savedShortcuts: diskText === null ? options.shortcuts : shortcutOptions(diskOptions.shortcuts)
    property string diskRevision: ""
    property var firstSource: null
    property bool saveQueued: false
    readonly property var languages: Translations.languages
    readonly property var activeLanguage: Translations.languageFor(options.language)
    readonly property string language: options.language
    readonly property string localeName: activeLanguage.locale
    readonly property var locale: Qt.locale(localeName)
    readonly property string mode: options.mode
    readonly property var wallpaperFolders: options.wallpaperFolders.length ? options.wallpaperFolders : [defaultWallpaperFolder]
    readonly property var preferred: schemes.find(scheme => scheme.key === options.scheme) ?? schemes[0]
    readonly property var darkScheme: schemes.find(scheme => scheme.key === options.darkScheme && !scheme.lightOnly) ?? schemes[0]
    readonly property var lightScheme: preferred.lightOnly ? preferred : preferred.light ?? schemes.find(scheme => scheme.key === "latte")
    readonly property var activePalette: accentPreview ?? withAccent(mode === "light" ? lightScheme
        : mode === "dark" ? darkScheme : preferred)
    readonly property bool materialYouEnabled: options.materialYou
    readonly property var wallpaperPalettes: wallpaperColors.palettes
    readonly property string wallpaperColorStatus: wallpaperColors.status

    readonly property MaterialYou.WallpaperColors wallpaperColors: MaterialYou.WallpaperColors {
        enabled: store.materialYouEnabled
        scheme: store.options.materialYouStyle
    }

    readonly property Timer saveTimer: Timer {
        interval: 400
        onTriggered: store.save()
    }

    readonly property Connections quit: Connections {
        target: Qt.application
        function onAboutToQuit() {
            if (!store.saveQueued && !store.saveTimer.running)
                return
            const draft = Addon.Storage.file(`appearance-quit-${Date.now().toString(36)}-${Math.random().toString(36).slice(2)}.json`)
            if (draft === "" || !FileStore.write(draft, JSON.stringify(Object.assign({}, store.diskOptions, store.options), null, 2)))
                console.warn("Could not preserve pending appearance edits.")
        }
    }

    readonly property Process storage: Process {
        shell: false
        timeout: 15000
        format: "json"
        encoding: "utf-8"
        onFinished: {
            const result = data
            Qt.callLater(() => store.storageFinished(result))
        }
        onFailed: Qt.callLater(() => store.storageFailed("helper failed"))
    }
    property string storageOperation: ""
    Component.onCompleted: {
        if (preferencePath !== "")
            runStorage("Inspect", [])
        else
            storageFailed("no data folder")
    }

    function orreryColors(key: string, name: string, source: var, light: bool): var {
        return {
            key: key, name: name, base: source.bg, mantle: source.menu, crust: source.bg,
            surface0: source.menu, surface1: source.border, surface2: source.barBorder,
            text: source.text, subtext: source.text, onAccent: light ? "#ffffff" : source.bg,
            accent: source.accent, green: source.success, yellow: source.warning, red: source.critical,
            blue: source.accent, sky: source.accent, mauve: source.accent
        }
    }

    function orrery(key: string, name: string, dark: var, light: var): var {
        const scheme = orreryColors(key, name, dark, false)
        scheme.light = orreryColors(key, name, light, true)
        return scheme
    }

    function parseOptions(text: string): var {
        try {
            const parsed = JSON.parse(text)
            return parsed !== null && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : null
        } catch (_) {
            return null
        }
    }

    function readOptions(path: string): var {
        return path !== "" && FileStore.exists(path) ? parseOptions(FileStore.read(path)) : null
    }

    function loadOptions(saved: var): var {
        // Keep the public storage keys. Recover side-only overrides when no top label was saved.
        const widgetText = saved.widgetText && typeof saved.widgetText === "object" && !Array.isArray(saved.widgetText)
            ? Object.assign({}, saved.widgetText) : {}
        for (const key of Object.keys(widgetText)) {
            if (key.startsWith("vertical:")) {
                const target = "horizontal:" + key.slice(9)
                if (typeof widgetText[target] !== "boolean" && typeof widgetText[key] === "boolean")
                    widgetText[target] = widgetText[key]
                delete widgetText[key]
            }
        }
        const barRadius = Number.isFinite(saved.barRadius) ? Math.max(0, Math.min(18, saved.barRadius)) : 0
        // Older profiles stored zero even when the slider was never touched.
        const floatingRadius = saved.floatingBarRadius === undefined && barRadius > 0
            ? barRadius : saved.floatingBarRadius
        const hasScheme = saved.scheme === "mocha" || schemes.some(item => item.key === saved.scheme)
        const legacy = !hasScheme && FileStore.exists(legacyPreferencePath) ? FileStore.read(legacyPreferencePath).trim() : ""
        const original = hasScheme ? saved.scheme
            : schemes.some(item => item.key === legacy) ? legacy : "mocha"
        const scheme = original === "mocha" ? mocha.key : original
        const dark = typeof saved.darkScheme === "string" ? saved.darkScheme : original
        const selected = {}
        for (const key of Object.keys(catppuccinColors)) {
            const name = saved.catppuccinAccents?.[key]
            selected[key] = catppuccinNames.includes(name) ? name
                : key === mocha.key && (original === "mocha" || dark === "mocha") ? "Lavender" : "Mauve"
        }
        const schemeAccents = {}
        for (const key of Object.keys(accents)) {
            const name = saved.schemeAccents?.[key]
            if (!catppuccinColors[key] && Object.keys(accents[key]).includes(name))
                schemeAccents[key] = name
        }
        return {
            scheme: scheme,
            darkScheme: dark === "mocha" ? mocha.key : dark,
            catppuccinAccents: selected,
            schemeAccents: schemeAccents,
            mode: ["palette", "system", "dark", "light"].includes(saved.mode) ? saved.mode : "palette",
            materialYou: saved.materialYou === true,
            materialYouVariant: ["auto", "light", "dark"].includes(saved.materialYouVariant)
                ? saved.materialYouVariant : "auto",
            materialYouStyle: materialYouStyles.some(style => style.key === saved.materialYouStyle)
                ? saved.materialYouStyle : "scheme-tonal-spot",
            language: Translations.languageFor(saved.language).code,
            systemAccent: saved.systemAccent === true,
            barOutline: typeof saved.barOutline === "boolean" ? saved.barOutline : saved.seam === true,
            barFormat: saved.barFormat === "pills" ? "pills" : "classic",
            pillLinks: Array.isArray(saved.pillLinks) ? saved.pillLinks.filter(key => typeof key === "string") : [],
            widgetText,
            autoBarGroupInset: saved.autoBarGroupInset !== false,
            barTooltips: saved.barTooltips !== false,
            quickLaunchBarIcon: saved.quickLaunchBarIcon === true,
            alwaysShowNotificationIcon: saved.alwaysShowNotificationIcon === true,
            popupOutline: typeof saved.popupOutline === "boolean" ? saved.popupOutline : saved.popupSeam === true,
            barOpacity: Number.isFinite(saved.barOpacity) ? Math.max(55, Math.min(100, saved.barOpacity)) : 100,
            popupOpacity: Number.isFinite(saved.popupOpacity) ? Math.max(55, Math.min(100, saved.popupOpacity)) : 100,
            notificationPreviewTimeout: notificationPreviewDurations.some(item => item.timeout === saved.notificationPreviewTimeout)
                ? saved.notificationPreviewTimeout : 8000,
            barRadius,
            floatingBarRadius: Number.isFinite(floatingRadius) ? Math.max(0, Math.min(18, floatingRadius)) : null,
            popupRadius: Number.isFinite(saved.popupRadius)
                ? Math.max(0, Math.min(maxPopupRadius, Math.round(saved.popupRadius))) : null,
            weatherUnits: saved.weatherUnits === "imperial" ? "imperial" : "metric",
            windowsCheckHours: [6, 12, 24, 48].includes(saved.windowsCheckHours) ? saved.windowsCheckHours : 24,
            packageCheckHours: [1, 4, 8, 24].includes(saved.packageCheckHours) ? saved.packageCheckHours : 4,
            clockFormat: ["auto", "12h", "24h"].includes(saved.clockFormat) ? saved.clockFormat : "24h",
            showHolidays: saved.showHolidays !== false,
            wallpaperAutoChange: saved.wallpaperAutoChange === true,
            wallpaperTransition: wallpaperTransitions.includes(saved.wallpaperTransition) ? saved.wallpaperTransition : "circle_top",
            wallpaperInterval: wallpaperIntervals.includes(saved.wallpaperInterval) ? saved.wallpaperInterval : 5,
            wallpaperFolders: normalizeWallpaperFolders(Array.isArray(saved.wallpaperFolders)
                ? saved.wallpaperFolders : [saved.wallpaperFolder]),
            shortcuts: shortcutOptions(saved.shortcuts),
            keyDisplayTime: Number.isInteger(saved.keyDisplayTime) ? Math.max(500, Math.min(5000, saved.keyDisplayTime)) : 2000,
            keyPlacement: ["top", "center", "bottom"].includes(saved.keyPlacement) ? saved.keyPlacement : "bottom",
            hideEmptyWorkspaces: saved.hideEmptyWorkspaces === true,
            workspaceVirtualDesktops: saved.workspaceVirtualDesktops === true
        }
    }

    function shortcutOptions(saved: var): var {
        const result = {}
        for (const key of Object.keys(shortcutDefaults))
            result[key] = typeof saved?.[key] === "string" ? saved[key] : shortcutDefaults[key]
        result.panelScreen = saved?.panelScreen === "cursor" ? "cursor" : shortcutDefaults.panelScreen
        return result
    }

    function shortcutText(keys: string): string {
        if (keys === "")
            return translate("appearance.shortcutOff")
        return keys.split("+").map(key => {
            if (key === "space")
                return translate("appearance.shortcutSpace")
            return key.length === 1 || /^f\d+$/.test(key)
                ? key.toUpperCase() : key.charAt(0).toUpperCase() + key.slice(1)
        }).join("+")
    }

    function normalizeWallpaperFolders(folders: var): var {
        const paths = []
        const seen = new Set()
        for (const folder of folders) {
            if (typeof folder !== "string" || !folder.trim())
                continue
            const path = FileStore.resolve(folder)
            const key = path.replace(/\\/g, "/").replace(/\/+$/, "").toLowerCase()
            if (key && !seen.has(key)) {
                seen.add(key)
                paths.push(path)
            }
        }
        return paths
    }

    function addWallpaperFolder(folder: string): bool {
        const next = normalizeWallpaperFolders([...options.wallpaperFolders, folder])
        if (next.length === options.wallpaperFolders.length)
            return false
        return updateOptions({ wallpaperFolders: next })
    }

    function translate(key: string): string {
        return Translations.translate(key, activeLanguage)
    }

    function popupSurface(fill: color): color {
        return Qt.alpha(fill, fill.a * options.popupOpacity / 100)
    }

    function select(key, accent = "") {
        const scheme = schemes.find(item => item.key === key)
        if (!scheme)
            return
        const changes = { scheme: key, darkScheme: scheme.lightOnly ? darkScheme.key : key,
            mode: "palette", materialYou: false }
        if (accents[key] && Object.keys(accents[key]).includes(accent)) {
            const field = catppuccinColors[key] ? "catppuccinAccents" : "schemeAccents"
            changes[field] = Object.assign({}, options[field], { [key]: accent })
            changes.systemAccent = false
        }
        updateOptions(changes)
    }

    function restoreWidgetOptions() {
        const saved = loadOptions(diskText === null ? initialOptions : diskOptions)
        options = Object.assign({}, options, { pillLinks: saved.pillLinks, widgetText: saved.widgetText })
    }

    function updateOptions(changes, delayed = false) {
        if (!writable) {
            saveFailed = true
            if (storageOperation === "" && preferencePath !== "")
                runStorage("Inspect", [])
            return false
        }
        options = Object.assign({}, options, changes)
        if (delayed)
            saveTimer.restart()
        else
            save()
        return !saveFailed
    }

    function save() {
        saveTimer.stop()
        if (storageOperation !== "") {
            saveQueued = true
            return
        }
        if (!writable) {
            saveFailed = true
            return
        }
        const text = JSON.stringify(Object.assign({}, diskOptions, options), null, 2)
        if (diskText === null) {
            publish(firstSource, text, "Publish")
            return
        }
        if (text !== diskText)
            publish({ revision: diskRevision }, text, "Update")
    }

    function runStorage(operation: string, args: list<string>) {
        storageOperation = operation
        storage.command = [FileStore.resolve("%SystemRoot%/System32/WindowsPowerShell/v1.0/powershell.exe"),
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("../../integrations/AdoptAppearance.ps1").toString()),
            "-Operation", operation, "-Destination", FileStore.resolve(preferencePath)].concat(args)
        storage.run()
    }

    function publish(source: var, text: string, operation: string) {
        const args = source.status ? ["-Source", source.status] : []
        if (source.revision)
            args.push("-Revision", source.revision)
        if (text !== "") {
            // Keep the payload out of the command line and use a unique same-volume staging file.
            const stage = preferencePath + "." + Date.now().toString(36) + "-" + Math.random().toString(36).slice(2) + ".tmp"
            if (!FileStore.write(stage, text) || FileStore.read(stage) !== text) {
                storageFailed("could not stage preferences")
                return
            }
            args.push("-Payload", FileStore.resolve(stage))
        }
        runStorage(operation || "Publish", args)
    }

    function useDestination(text: string, keepEdits: bool) {
        const parsed = parseOptions(text)
        if (parsed === null) {
            storageFailed("invalid destination JSON")
            return
        }
        diskText = text
        diskOptions = parsed
        if (!keepEdits)
            options = loadOptions(parsed)
        writable = true
        saveFailed = false
        Addon.GettingStartedState.appearanceProfile = true
        Addon.GettingStartedState.appearanceChecked = true
    }

    function storageFinished(result: var) {
        if (result?.orphaned > 0)
            console.warn("Orphaned store temporaries retained: appearance", result.orphaned)
        const operation = storageOperation
        storageOperation = ""
        const status = result?.status ?? "no result"
        if (status === "destination" || status === "published" || status === "updated") {
            diskRevision = result.revision
            useDestination(result.text, status === "updated" || (status === "published" && writable))
            if (result.receiptFailed)
                console.warn("Could not record the appearance migration receipt.")
            if (operation === "Publish" && status === "destination") {
                saveQueued = false
                saveFailed = true
            } else if (saveQueued) {
                saveQueued = false
                save()
            }
        } else if (status === "legacy") {
            if (parseOptions(result.text) === null)
                storageFailed("invalid legacy JSON")
            else
                publish(result, "", "Publish")
        } else if (status === "palette" || status === "missing") {
            const key = (result.text ?? "").trim()
            if (status === "palette" && schemes.some(scheme => scheme.key === key)) {
                publish(result, JSON.stringify(loadOptions({ scheme: key }), null, 2), "Publish")
            } else {
                firstSource = result
                writable = true
                saveFailed = false
                Addon.GettingStartedState.appearanceProfile = status === "palette"
                Addon.GettingStartedState.appearanceChecked = true
            }
        } else {
            storageFailed(status)
        }
    }

    function storageFailed(reason: string) {
        storageOperation = ""
        saveQueued = false
        writable = false
        saveFailed = true
        Addon.GettingStartedState.appearanceProfile = true
        Addon.GettingStartedState.appearanceChecked = true
        console.warn("Appearance preferences are read-only:", reason)
    }

    function flush() {
        if (saveTimer.running)
            save()
    }
}
