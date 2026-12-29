import QtQml
import "../themes/ColorSchemes"

QtObject {
    required property string route
    required property string query
    required property var widgetNames

    readonly property var sections: [
        { label: "settings.appearance", detail: "settings.appearanceHint", icon: "\ue40a", pages: ["colors", "popup", "gallery"] },
        { label: "appearance.barTab", detail: "appearance.barSectionHint", icon: "\ue8b8", pages: ["bar"] },
        { label: "widgets.tab", detail: "settings.widgetsHint", icon: "\ue1bd", pages: ["order", "links", "text", "options"] },
        { label: "appearance.shortcutsTab", detail: "appearance.shortcutsSectionHint", icon: "\ue312", pages: ["shortcuts"] },
        { label: "settings.general", detail: "settings.generalHint", icon: "\ue30a", pages: ["general"] }
    ]
    readonly property var widgetOptions: ["weather", "clock", "hardware", "updates", "notifications", "launcher", "workspaces"]
    readonly property var pages: ({
        colors: ["appearance.colorsTab", "appearance.colorMode", "appearance.colorScheme", "appearance.accentColor",
            "appearance.materialYouStyle", "appearance.useWallpaperColors", "appearance.windowsAccentColor", "Material You"],
        popup: ["appearance.popupStyle", "appearance.popupOpacity", "appearance.popupCorners", "appearance.popupOutlines"],
        gallery: ["appearance.galleryTab", "appearance.galleryFolders", "appearance.galleryRotation", "appearance.galleryAutoChange",
            "appearance.galleryTransition", "appearance.galleryTransitionHint", "common.wallpapers"],
        bar: ["appearance.barTab", "appearance.barFormatClassic", "appearance.barFormatPills", "appearance.straightBar", "appearance.floatingBar", "appearance.barOpacity",
            "appearance.barOutline", "appearance.barCorners", "appearance.barGroupInset", "appearance.barTooltips"],
        order: ["settings.organize", "appearance.widgetsSectionHint", "widgets.moveTogether", "hardware.barIndicators", "widgets.tab"],
        links: ["settings.group", "widgets.pillGroups", "widgets.resetLinks"],
        text: ["hardware.indicatorText"],
        options: ["settings.options", "settings.widgetOptions"],
        shortcuts: ["appearance.shortcutsTab", "launcher.quickLaunch", "appearance.galleryTab", "clipboard.clipboard", "appearance.shortcutPanelScreen", "showKeys.title"],
        general: ["settings.general", "appearance.language", "appearance.systemScreens", "appearance.systemUpdates"],
        weather: ["weather.title", "appearance.weatherLocation", "appearance.weatherUnits", "weather.temperature"],
        clock: ["calendar.calendar", "appearance.clockFormat", "appearance.clock12h", "appearance.clock24h", "calendar.showHolidays"],
        hardware: ["hardware.title", "appearance.hardwareSectionHint", "hardware.adapter", "hardware.speedUnit", "hardware.networkMode",
            "hardware.refreshInterval", "hardware.cpuBarMetric", "hardware.gpuBarMetric", "hardware.mainDisk", "weather.temperature", "RAM"],
        updates: ["updates.title", "updates.schedule", "Windows Update", "Winget", "Scoop"],
        notifications: ["common.notifications", "appearance.alwaysShowNotificationIcon", "appearance.notificationPreviewDuration"],
        launcher: ["launcher.quickLaunch", "appearance.quickLaunchBarIcon"],
        workspaces: ["widgets.workspaces", "appearance.hideEmptyWorkspaces", "appearance.workspaceVirtualDesktops"]
    })
    readonly property bool inOptions: widgetOptions.includes(route)
    readonly property var currentSection: sections.find(s => s.pages.includes(inOptions ? "options" : route))
    readonly property var destinations: {
        const term = searchable(query.trim())
        if (!term)
            return route === "options" ? widgetOptions : []
        const titles = []
        const matches = []
        for (const key of Object.keys(pages)) {
            if (searchable(pageLabel(key)).includes(term)) {
                titles.push(key)
                continue
            }
            const keywords = pages[key].slice(1)
            if (key === "order")
                keywords.push(...Object.values(widgetNames))
            if (keywords.some(name => searchable(ColorSchemes.translate(name)).includes(term))
                    || (key === "colors" && ColorSchemes.schemes.some(s => searchable(s.name).includes(term))))
                matches.push(key)
        }
        return titles.concat(matches)
    }

    function searchable(value: string): string {
        return value.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    }

    function pageLabel(key: string): string {
        return ColorSchemes.translate(pages[key][0])
    }

    function sectionLabel(key: string): string {
        const section = sections.find(s => s.pages.includes(key))
        return section ? ColorSchemes.translate(section.label)
            : ColorSchemes.translate("widgets.tab") + " › " + pageLabel("options")
    }
}
