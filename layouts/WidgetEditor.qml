pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import Yasb.Bar
import "../themes/ColorSchemes"
import "../widgets/HardwareMonitor" as Hardware
import "TopBarConfig.js" as BarConfig
import "scartoni.felidbar" as Addon

QtObject {
    id: editor

    required property BarBase anchor
    required property bool previewActive
    property var widgetBlock: null
    property var widgetGroups: []
    property var widgetSelection: ({})
    property var installed: null
    property int nextIndex: -1
    readonly property var available: {
        if (!installed || !widgetBlock)
            return []
        const used = new Set([].concat(...widgetGroups).map(entry => entry.widgetId.toLowerCase()))
        return Object.keys(installed).filter(key => BarConfig.externalId(key) && !used.has(key)).sort().map(key => installed[key].id)
    }
    readonly property Process inventory: Process {
        active: false
        shell: false
        format: "json"
        encoding: "utf-8"
        timeout: 10000
        command: [FileStore.resolve("%SystemRoot%/System32/WindowsPowerShell/v1.0/powershell.exe"),
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("InstalledWidgets.ps1").toString())]
        onFinished: {
            const result = {}
            for (const entry of data.widgets)
                result[entry.id.toLowerCase()] = entry
            editor.installed = result
        }
        onFailed: editor.widgetMessageKey = "widgets.scanFailed"
    }
    function scanWidgets() {
        if (inventory.running)
            return
        installed = null
        inventory.run()
    }

    function missing(entry): bool {
        return installed !== null && BarConfig.externalId(entry.widgetId) && !installed[entry.widgetId.toLowerCase()]
    }

    function addWidget(id: string) {
        if (!available.includes(id))
            return
        const groups = widgetGroups.slice()
        groups[1] = groups[1].concat([{ index: nextIndex--, name: id, widgetId: id, enabled: true }])
        widgetGroups = groups
        widgetMessageKey = ""
    }

    function removeEntry(entry) {
        if (entry.index >= 0 && !missing(entry))
            return
        selectWidget(entry, entry.enabled)
        widgetGroups = widgetGroups.map(group => group.filter(item => item.index !== entry.index))
    }
    readonly property bool widgetOrderChanged: widgetBlock !== null && widgetGroups.some((entries, group) => {
        const original = widgetBlock.groups[group].entries
        return entries.length !== original.length
            || entries.some((entry, index) => entry.index !== original[index].index)
    })
    readonly property bool editPills: ColorSchemes.options.barFormat === "pills"
    property var linkEdits: null
    readonly property var linkDraft: linkEdits ?? ColorSchemes.options.pillLinks
    property var textDraft: null
    readonly property var textChoices: BarConfig.widgetText(textDraft ?? ColorSchemes.options.widgetText ?? {})
    readonly property var textPreview: previewActive ? textDraft : null
    property var indicatorDraft: null
    readonly property var indicatorLayout: indicatorDraft ?? Hardware.IndicatorPreferences.layout
    readonly property var indicatorPreview: previewActive ? indicatorDraft : null
    property bool moveTogether: false
    readonly property bool linksChanged: editPills && linkEdits !== null
        && (linkEdits.length !== ColorSchemes.options.pillLinks.length
            || linkEdits.some((key, i) => key !== ColorSchemes.options.pillLinks[i]))
    readonly property var linkPreview: previewActive && linksChanged ? linkDraft : null
    readonly property bool widgetConfigChanged: widgetOrderChanged || Object.keys(widgetSelection).length > 0
    readonly property bool widgetsChanged: widgetConfigChanged || linksChanged || indicatorDraft !== null || textDraft !== null
    readonly property var widgetPreview: previewActive && widgetConfigChanged
        ? previewWidgetGroups() : null
    property string widgetMessageKey: ""
    property var pendingWidgets: null
    readonly property var groupLabels: BarConfig.slotNames.map(key => ColorSchemes.translate("widgets." + key))
    readonly property var fixedWidgets: ["ControlCenter", "PowerMenu"]
    readonly property var widgetNames: ({
        ControlCenter: "controlCenter.controlCenter",
        Notes: "records.title",
        "local.clipboardhistory": "clipboard.clipboard",
        Wallpapers: "appearance.galleryTab",
        KomorebiLayout: "komorebi.activeLayout",
        KomorebiWorkspaces: "widgets.workspaces",
        ActiveWindow: "widgets.activeWindow",
        QuickLaunch: "launcher.quickLaunch",
        Weather: "weather.title",
        Clock: "day.clock",
        Day: "day.title",
        AudioVisualizer: "widgets.audioVisualizer",
        Media: "widgets.media",
        Systray: "systray.systemTray",
        HardwareMonitor: "hardware.title",
        SystemUpdates: "updates.title",
        Volume: "common.volume",
        Notifications: "common.notifications",
        PowerMenu: "power.powerMenu"
    })

    readonly property Connections persistence: Connections {
        target: ColorSchemes

        function onDiskOptionsChanged() {
            if (editor.pendingWidgets)
                Qt.callLater(editor.finishWidgetApply)
        }

        function onSaveFailedChanged() {
            if (ColorSchemes.saveFailed && editor.pendingWidgets)
                Qt.callLater(editor.finishWidgetApply)
        }
    }

    readonly property Connections indicatorPersistence: Connections {
        target: Hardware.IndicatorPreferences.storage
        function onSettled() {
            if (editor.pendingWidgets?.indicators)
                Qt.callLater(editor.finishWidgetApply)
        }
    }

    function stageIndicators(changes: var) {
        const next = Object.assign({}, indicatorLayout, changes)
        indicatorDraft = JSON.stringify(next) === JSON.stringify(Hardware.IndicatorPreferences.layout) ? null : next
        widgetMessageKey = ""
    }

    function loadWidgets() {
        textDraft = null
        indicatorDraft = null
        linkEdits = null
        moveTogether = false
        widgetBlock = BarConfig.widgetBlock(FileStore.read("config.yaml"), anchor.name)
        const groups = widgetBlock ? widgetBlock.groups.map(group => group.entries) : []
        const fixed = [].concat(...groups).filter(entry => fixedWidgets.includes(entry.name))
        if (fixed.length) {
            const movable = groups.map(entries => entries.filter(entry => !fixedWidgets.includes(entry.name)))
            movable[0].unshift(...fixed.filter(entry => entry.name === "ControlCenter"))
            movable[2].push(...fixed.filter(entry => entry.name === "PowerMenu"))
            widgetGroups = movable
        } else {
            widgetGroups = groups
        }
        widgetSelection = {}
        widgetMessageKey = widgetBlock ? "" : "widgets.configUnsupported"
    }

    function previewWidgetGroups(): var {
        const names = BarConfig.slotNames
        const loaded = new Map()
        for (let group = 0; group < names.length; ++group) {
            const widgets = Array.from(anchor.context.widgets[names[group]] ?? [])
            const entries = widgetBlock.groups[group].entries.filter(entry => entry.enabled
                && (!missing(entry) || widgets.some(widget => widget.name === entry.widgetId)))
            if (entries.length !== widgets.length || entries.some((entry, index) => entry.widgetId !== widgets[index].name))
                return null
            entries.forEach((entry, index) => loaded.set(entry.index, widgets[index]))
        }
        return widgetGroups.map((entries, group) => {
            const ordered = entries.filter(entry => !missing(entry) && (widgetSelection[entry.index] ?? entry.enabled))
            const original = widgetBlock.groups[group].entries.filter(entry => entry.enabled).map(entry => entry.index)
            if (ordered.length === original.length && ordered.every((entry, position) => entry.index === original[position]))
                return null
            const widgets = ordered.map(entry => loaded.get(entry.index) ?? previewWidgetFile(entry.widgetId))
            return widgets.includes(null) ? null : widgets
        })
    }

    function previewWidgetFile(name: string): var {
        const folder = `../widgets/${name}`
        if (name === "local.clipboardhistory")
            return { name, url: Qt.resolvedUrl(`${folder}/ClipboardHistory.qml`) }
        if (name.includes(".")) {
            const entry = installed?.[name.toLowerCase()]
            return entry ? { name, url: Qt.resolvedUrl(`../widgets/${entry.id}/${entry.file}`) } : null
        }
        const localUrl = Qt.resolvedUrl(`${folder}/${name}.qml`)
        const manifestUrl = Qt.resolvedUrl(`${folder}/manifest.json`)
        const hasLocalFile = FileStore.exists(String(localUrl))
        if (hasLocalFile && !FileStore.exists(String(manifestUrl)))
            return { name, url: localUrl }

        // Disabled entries have no URL in BarContext. Resolve built-ins through the installed module.
        const builtin = name.includes(".") || BarConfig.preferenceKey(name) !== name ? null : Qt.createComponent("Yasb.Widgets", name)
        const builtinUrl = builtin?.status === Component.Ready ? String(builtin.url) : ""
        builtin?.destroy()
        if (hasLocalFile) {
            try {
                const manifest = JSON.parse(FileStore.read(String(manifestUrl)))
                const catalogUrl = builtinUrl.replace(/[^/]+\/[^/]+$/, "widgets.json")
                const version = catalogUrl && FileStore.exists(catalogUrl)
                    ? JSON.parse(FileStore.read(catalogUrl)).widgets.find(widget => widget.id.toLowerCase() === name.toLowerCase())?.version
                    : undefined
                if (manifest.id?.toLowerCase() === name.toLowerCase() && (version === undefined || manifest.version === version))
                    return { name, url: localUrl }
            } catch (error) {
                // Match YASB's fallback to the built-in when a local manifest cannot be used.
            }
        }
        return builtinUrl ? { name, url: builtinUrl } : null
    }

    function selectWidget(entry, enabled) {
        const selection = Object.assign({}, widgetSelection)
        if (enabled === entry.enabled)
            delete selection[entry.index]
        else
            selection[entry.index] = enabled
        widgetSelection = selection
        widgetMessageKey = ""
    }

    function neighbor(entries, row, step) {
        for (let i = row + step; i >= 0 && i < entries.length; i += step) {
            const entry = entries[i]
            if (fixedWidgets.includes(entry.name))
                break
            if (widgetSelection[entry.index] ?? entry.enabled)
                return i
        }
        return -1
    }

    function toggleText(name: string) {
        const saved = ColorSchemes.options.widgetText
        const next = Object.assign({}, textDraft ?? saved)
        const key = BarConfig.textKey(name)
        const value = !textChoices[name]
        if (value === BarConfig.textDefaults()[name])
            delete next[key]
        else
            next[key] = value
        const keys = Object.keys(next)
        textDraft = keys.length === Object.keys(saved).length && keys.every(key => next[key] === saved[key]) ? null : next
        widgetMessageKey = ""
    }

    function toggleLink(a, b) {
        const key = BarConfig.linkKey(a, b)
        linkEdits = linkDraft.includes(key) ? linkDraft.filter(item => item !== key) : linkDraft.concat(key).sort()
        widgetMessageKey = ""
    }

    function moveRange(entries, row) {
        const range = [row, row]
        if (!editPills || !moveTogether || !(widgetSelection[entries[row].index] ?? entries[row].enabled))
            return range
        for (const step of [-1, 1]) {
            let current = row
            let next = neighbor(entries, current, step)
            while (next >= 0 && BarConfig.linked(entries[current].name, entries[next].name, linkDraft)) {
                current = next
                next = neighbor(entries, current, step)
            }
            range[step < 0 ? 0 : 1] = current
        }
        return range
    }

    function widgetDropRow(group: int, row: int, length: int): int {
        const entries = widgetGroups[group]
        const first = entries[0]?.name === "ControlCenter" ? 1 : 0
        const last = entries[entries.length - 1]?.name === "PowerMenu" ? length - 1 : length
        return Math.max(first, Math.min(row, last))
    }

    function dropDelta(group, range, delta) {
        const [first, last] = range
        const entries = widgetGroups[group]
        const target = widgetDropRow(group, first + delta, entries.length - (last - first + 1))
        if (!editPills || !moveTogether || target === first ||
                !(widgetSelection[entries[first].index] ?? entries[first].enabled))
            return target - first
        // Snap to the far edge of the destination pill instead of splitting it.
        const down = target > first
        const edge = down ? last : first
        let row = edge + target - first
        if (!(widgetSelection[entries[row].index] ?? entries[row].enabled))
            row = neighbor(entries, row, down ? 1 : -1)
        if (row < 0)
            return 0
        return moveRange(entries, row)[down ? 1 : 0] - edge
    }

    function moveWidget(fromGroup: int, fromRow: int, toGroup: int, toRow: int): int {
        const entry = widgetGroups[fromGroup]?.[fromRow]
        if (!entry || fixedWidgets.includes(entry.name))
            return fromRow
        const [first, last] = moveRange(widgetGroups[fromGroup], fromRow)
        const count = last - first + 1
        const same = fromGroup === toGroup
        const length = widgetGroups[toGroup].length - (same ? count : 0)
        const position = widgetDropRow(toGroup, same ? toRow - (fromRow - first) : toRow, length)
        if (same && first === position)
            return fromRow
        const groups = widgetGroups.slice()
        groups[fromGroup] = groups[fromGroup].slice()
        let moved = groups[fromGroup].splice(first, count)
        const together = editPills && moveTogether && (widgetSelection[entry.index] ?? entry.enabled)
        const enabled = item => widgetSelection[item.index] ?? item.enabled
        if (!same) {
            groups[toGroup] = groups[toGroup].slice()
            if (together) {
                groups[fromGroup].splice(first, 0, ...moved.filter(item => !enabled(item)))
                moved = moved.filter(enabled)
            }
        }
        groups[toGroup].splice(position, 0, ...moved)
        if (same && together) {
            const ordered = groups[fromGroup].filter(enabled)
            let cursor = 0
            groups[fromGroup] = widgetGroups[fromGroup].map(item => enabled(item) ? ordered[cursor++] : item)
        }
        widgetGroups = groups
        widgetMessageKey = ""
        return groups[toGroup].indexOf(entry)
    }

    function applyWidgets() {
        if (!widgetsChanged || pendingWidgets)
            return
        const text = FileStore.read("config.yaml")
        const current = BarConfig.widgetBlock(text, anchor.name)
        if (!current || current.body !== widgetBlock?.body) {
            loadWidgets()
            if (widgetBlock)
                widgetMessageKey = "widgets.configChanged"
            return
        }
        // A YAML write rebuilds the bar. Finish both preference writes first.
        const appearance = {}
        if (linksChanged)
            appearance.pillLinks = linkDraft
        if (textDraft)
            appearance.widgetText = textDraft
        pendingWidgets = {
            original: text,
            updated: widgetConfigChanged ? BarConfig.withWidgets(text, current, widgetGroups, widgetSelection) : text,
            appearance: Object.keys(appearance).length ? appearance : null,
            indicators: indicatorDraft,
            previousIndicators: Hardware.IndicatorPreferences.options,
            previous: { pillLinks: ColorSchemes.options.pillLinks, widgetText: ColorSchemes.options.widgetText }
        }
        if (pendingWidgets.appearance)
            ColorSchemes.updateOptions(pendingWidgets.appearance)
        finishWidgetApply()
    }

    function finishWidgetApply() {
        const edit = pendingWidgets
        if (!edit)
            return
        if (edit.appearance) {
            if (ColorSchemes.saveFailed) {
                pendingWidgets = null
                ColorSchemes.restoreWidgetOptions()
                widgetMessageKey = "widgets.saveFailed"
                return
            }
            if (ColorSchemes.storageOperation !== "" || ColorSchemes.saveQueued)
                return
            if (Object.keys(edit.appearance).some(key =>
                    JSON.stringify(ColorSchemes.diskOptions[key]) !== JSON.stringify(edit.appearance[key]))) {
                pendingWidgets = null
                widgetMessageKey = "widgets.configChanged"
                return
            }
        }
        if (edit.indicators) {
            const prefs = Hardware.IndicatorPreferences
            if (!edit.savingIndicators) {
                edit.savingIndicators = true
                if (prefs.save(Object.assign({}, edit.previousIndicators, edit.indicators)))
                    return
            }
            if (prefs.storage.state === "saving")
                return
            if (prefs.saveFailed || JSON.stringify(prefs.layout) !== JSON.stringify(edit.indicators)) {
                if (edit.appearance)
                    ColorSchemes.updateOptions(edit.previous)
                pendingWidgets = null
                widgetMessageKey = "hardware.indicatorSaveFailed"
                return
            }
        }
        pendingWidgets = null
        if (edit.updated !== edit.original) {
            const changed = FileStore.read("config.yaml") !== edit.original
            if (changed || !Addon.Storage.saveConfig(edit.updated, edit.original)) {
                if (edit.indicators)
                    Hardware.IndicatorPreferences.save(edit.previousIndicators)
                if (edit.appearance)
                    ColorSchemes.updateOptions(edit.previous)
                widgetMessageKey = changed ? "widgets.configChanged" : "widgets.saveFailed"
                return
            }
        }
        loadWidgets()
        if (Addon.Storage.exportOnly && edit.updated !== edit.original)
            widgetMessageKey = "appearance.configExported"
    }
}
