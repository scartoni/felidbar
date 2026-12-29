pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import "Sensors.js" as Sensors
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"
import "Drives" as DriveUi
import "Drives/drives-logic.js" as DriveLogic

Item {
    id: hardware

    component Settings: QtObject {
        required property Theme theme
        property int gpuIndex: 0
        property string interfaceName: "auto"
        property string lhmUrl: "http://localhost:8085/data.json"
        property int popupWidth: 510
        property color cpuColor: (theme as Themes.FelidbarTheme)?.processorAccent ?? theme.colors.accent
        property color memoryColor: theme.colors.accent
        property color gpuColor: (theme as Themes.FelidbarTheme)?.clockAccent ?? theme.colors.accent
        property color downloadColor: (theme as Themes.FelidbarTheme)?.weatherAccent ?? theme.colors.accent
        property color uploadColor: theme.colors.textSecondary
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: hardware.theme }
    readonly property DriveUi.DriveSettings driveSettings: DriveUi.DriveSettings { theme: hardware.theme }
    readonly property string title: ColorSchemes.translate("hardware.title")
    readonly property string unavailable: ColorSchemes.translate("common.unavailable")
    readonly property var preferences: IndicatorPreferences.options
    readonly property var indicatorLayout: bar.appearance?.widgetEditor.indicatorPreview ?? IndicatorPreferences.layout
    readonly property bool pills: ColorSchemes.options.barFormat === "pills"
    readonly property var pillBreaks: {
        const breaks = []
        if (pills) {
            for (let i = 1; i < indicators.count; ++i) {
                const item = indicators.itemAt(i)
                if (item?.before) {
                    const origin = item.x
                    breaks.push({ end: origin - barStats.spacing, start: origin + item.before })
                }
            }
        }
        return breaks
    }
    readonly property int sensorRefresh: Math.max(5000, preferences.interval || driveSettings.popupInterval)
    readonly property bool diskPage: popup.visible && (popup.isOverview || popup.page === "disks")
    readonly property bool cpuPage: popup.visible && (popup.isOverview || popup.page === "cpu")
    readonly property int diskPollInterval: diskPage ? sensorRefresh : driveSettings.updateInterval
    readonly property bool gpuAvailable: gpu.available
    readonly property var networkInterfaces: network.data.interfaces
    readonly property bool cpuTemperatureMode: preferences.cpuMetric === "temperature"
    readonly property bool gpuTemperatureMode: preferences.gpuMetric === "temperature"
    property bool showAlternate: false
    property bool showCpuTemperatureRange: false
    property bool showGpuTemperatureRange: false
    property list<real> cpuHistory: []
    property list<real> gpuHistory: []
    property list<real> ramHistory: []
    property list<real> downloadHistory: []
    property list<real> uploadHistory: []
    property string sampledAdapter: ""
    property real cpuTemperature: NaN
    readonly property real gpuTemperature: gpu.available && gpu.data.temp > 0 ? gpu.data.temp : NaN
    property real cpuTemperatureMin: Infinity
    property real cpuTemperatureMax: -Infinity
    property real gpuTemperatureMin: Infinity
    property real gpuTemperatureMax: -Infinity
    readonly property real networkPeak: popup.visible && (popup.isOverview || popup.page === "network")
        ? Math.max(0, ...downloadHistory, ...uploadHistory) : 0
    readonly property var indicatorTitles: HardwareInventory.indicatorTitles
    readonly property var shownIndicators: IndicatorPreferences.visibleKeys(indicatorLayout, gpu.available)
    readonly property bool watchBarCpuTemperature: visible && cpuTemperatureMode && shownIndicators.includes("cpu")
    readonly property bool watchCpu: watchBarCpuTemperature || cpuPage
    readonly property bool watchDisks: diskPage || (visible && shownIndicators.includes("disk"))
    onCpuPageChanged: {
        if (cpuPage) {
            HardwareInventory.readCpuName()
            cpuSensorsReader.read()
        }
    }
    readonly property var diskReport: DriveLogic.evaluate(HardwareInventory.drives, driveSettings, ColorSchemes.translate)
    readonly property var barVolume: diskReport.disks.find(disk =>
        disk.letter === (preferences.disk || HardwareInventory.systemLetter)) ?? null
    readonly property var overviewDisks: barVolume
        ? [barVolume, ...diskReport.disks.filter(disk => disk.letter !== barVolume.letter)] : diskReport.disks
    readonly property string diskBarLabel: barVolume ? `${barVolume.letter}: ${barVolume.usedPercent}%` : "—"
    readonly property string diskSummary: diskReport.reason || (diskReport.disks.length === 0 ? unavailable
        : diskReport.disks.every(disk => disk.health >= 0)
            ? ColorSchemes.translate("drives.healthySummary") : ColorSchemes.translate("drives.unknownHealth"))
    readonly property color diskInk: diskReport.state === "critical" ? driveSettings.criticalColor
        : diskReport.state === "warning" ? driveSettings.warningColor : driveSettings.textColor
    readonly property string diskGlyph: diskReport.state === "critical" ? driveSettings.icons.critical
        : diskReport.state === "warning" ? driveSettings.icons.warning : driveSettings.icons.drive
    readonly property bool networkRatesAvailable: network.data.connected && network.data.interfaces.length > 0 && !network.error
    readonly property var indicatorGlyphs: ({
        cpu: "\ue30d", ram: "\uf7a3", disk: diskGlyph, network: "\ue9e4"
    })

    function indicatorValue(key: string): string {
        switch (key) {
        case "cpu":
            if (cpuTemperatureMode)
                return showCpuTemperatureRange ? temperatureRange(cpuTemperatureMin, cpuTemperatureMax) : temperature(cpuTemperature)
            return showAlternate ? frequency(cpu.data.freq.current) : percent(cpu.data.percent.total)
        case "ram":
            return showAlternate ? amount(ram.data.virtual.used) : percent(ram.data.virtual.percent)
        case "gpu":
            if (gpuTemperatureMode)
                return showGpuTemperatureRange ? temperatureRange(gpuTemperatureMin, gpuTemperatureMax) : temperature(gpuTemperature)
            return showAlternate ? amount(gpu.data.mem_used) : percent(gpu.data.utilization)
        case "disk":
            return diskBarLabel
        case "network":
            return networkRatesAvailable ? `↓${speed(network.data.downloadRate)}  ↑${speed(network.data.uploadRate)}` : "↓—  ↑—"
        }
        return ""
    }

    onCpuTemperatureModeChanged: showCpuTemperatureRange = false
    onGpuTemperatureModeChanged: showGpuTemperatureRange = false
    onCpuTemperatureChanged: {
        if (Number.isFinite(cpuTemperature)) {
            cpuTemperatureMin = Math.min(cpuTemperatureMin, cpuTemperature)
            cpuTemperatureMax = Math.max(cpuTemperatureMax, cpuTemperature)
        }
    }
    onGpuTemperatureChanged: {
        if (Number.isFinite(gpuTemperature)) {
            gpuTemperatureMin = Math.min(gpuTemperatureMin, gpuTemperature)
            gpuTemperatureMax = Math.max(gpuTemperatureMax, gpuTemperature)
        }
    }

    implicitWidth: barStats.implicitWidth
    implicitHeight: barStats.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()
    Component.onCompleted: HardwareInventory.attach(hardware)
    Component.onDestruction: {
        HardwareInventory.detach(hardware)
        popup.hide()
    }

    function number(value: real, digits: int): string {
        return value.toLocaleString(ColorSchemes.locale, "f", digits)
    }

    function percent(value: real): string {
        return ColorSchemes.translate("format.percent").arg(number(value, 0))
    }

    function celsius(value: real): string {
        return ColorSchemes.translate("hardware.celsius").arg(number(value, 0))
    }

    function frequency(mhz: real): string {
        return ColorSchemes.translate("hardware.gigahertz").arg(number(mhz / 1000, 2))
    }

    function amount(bytes: real): string {
        const units = ["B", "KB", "MB", "GB", "TB", "PB"]
        let index = 0
        while (bytes >= 1024 && index < units.length - 1) {
            bytes /= 1024
            ++index
        }
        return `${number(bytes, index === 0 ? 0 : 1)} ${units[index]}`
    }

    function speed(bytesPerSecond: real): string {
        const unit = preferences.unit
        if (unit === "KB" || unit === "MB") {
            const divisor = unit === "KB" ? 1024 : 1048576
            return ColorSchemes.translate("hardware.perSecond").arg(`${number(bytesPerSecond / divisor, 1)} ${unit}`)
        }
        if (unit === "bits") {
            const bits = bytesPerSecond * 8
            const index = bits >= 1e9 ? 3 : bits >= 1e6 ? 2 : bits >= 1e3 ? 1 : 0
            const units = ["b", "kb", "Mb", "Gb"]
            return ColorSchemes.translate("hardware.perSecond").arg(`${number(bits / 1000 ** index, index ? 1 : 0)} ${units[index]}`)
        }
        return ColorSchemes.translate("hardware.perSecond").arg(amount(bytesPerSecond))
    }

    function temperature(value: real): string {
        return Number.isFinite(value) ? celsius(value) : "—"
    }

    function temperatureRange(minimum: real, maximum: real): string {
        return Number.isFinite(minimum)
            ? ColorSchemes.translate("hardware.temperatureRange").arg(number(minimum, 0)).arg(number(maximum, 0))
            : "—"
    }

    function usage(used: real, total: real): string {
        return ColorSchemes.translate("hardware.usedOfTotal").arg(amount(used)).arg(amount(total))
    }

    function indicatorDetail(key: string): string {
        switch (key) {
        case "cpu":
            return Number.isFinite(cpuTemperature) ? temperature(cpuTemperature)
                : cpu.data.freq.current > 0 ? frequency(cpu.data.freq.current) : unavailable
        case "gpu":
            return gpu.data.temp > 0 ? temperature(gpu.data.temp) : unavailable
        case "ram":
            return ram.data.virtual.total > 0
                ? `${ColorSchemes.translate("memory.available")}: ${amount(ram.data.virtual.available)}` : unavailable
        case "disk":
            return barVolume ? DriveLogic.volumeText(barVolume, ColorSchemes.translate, ColorSchemes.locale) : unavailable
        case "network":
            return networkRatesAvailable
                ? `${ColorSchemes.translate("hardware.download")} ${speed(network.data.downloadRate)} · ${ColorSchemes.translate("hardware.upload")} ${speed(network.data.uploadRate)}`
                : unavailable
        }
        return ""
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const screen = hardware.Screen
        const px = start.x + (width - popup.width) / 2
        const py = start.y + height + gap
        popup.x = Math.round(Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8)))
        popup.y = Math.round(Math.max(screen.virtualY + 8, Math.min(py, screen.virtualY + popup.screenHeight - popup.height - 8)))
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
        } else {
            placePopup()
            popup.open()
        }
    }

    function openSection(section: string, keyboard: bool) {
        if (popup.visible && popup.page === section) {
            popup.close()
            return
        }
        popup.direct = true
        popup.page = section
        if (!popup.visible)
            togglePopup()
        if (keyboard)
            backButton.forceActiveFocus(Qt.TabFocusReason)
    }

    function openVolume(letter: string) {
        if (/^[a-z]$/i.test(letter)) {
            explorer.command = ["explorer.exe", letter + ":\\"]
            explorer.start()
        }
    }

    CpuMonitor {
        id: cpu
        updateInterval: hardware.preferences.interval || 2000
        onDataChanged: hardware.cpuHistory = [...hardware.cpuHistory, data.percent.total].slice(-60)
    }

    LhmReader {
        id: cpuSensorsReader
        endpoint: hardware.settings.lhmUrl
        active: endpoint !== ""
        polling: hardware.watchCpu
        interval: hardware.cpuPage ? hardware.sensorRefresh : hardware.driveSettings.updateInterval
        timeout: 2500
        onSample: tree => hardware.cpuTemperature = tree !== null ? Sensors.cpuTemperature(tree) : NaN
    }

    Process { id: explorer }

    MemoryMonitor {
        id: ram
        updateInterval: hardware.preferences.interval || 5000
        onDataChanged: {
            if (data.virtual.total > 0)
                hardware.ramHistory = [...hardware.ramHistory, data.virtual.percent].slice(-60)
        }
    }

    GpuMonitor {
        id: gpu
        gpuIndex: hardware.settings.gpuIndex
        updateInterval: hardware.preferences.interval || 2000
        onDataChanged: if (data.name)
            hardware.gpuHistory = [...hardware.gpuHistory, data.utilization].slice(-60)
    }

    NetworkTrafficMonitor {
        id: network
        interfaceName: hardware.preferences.adapter || hardware.settings.interfaceName
        updateInterval: hardware.preferences.interval || 2000
        onDataChanged: {
            const adapter = data.connected ? data.adapterName : ""
            if (adapter !== hardware.sampledAdapter || (!data.connected && hardware.downloadHistory.length)) {
                hardware.sampledAdapter = adapter
                hardware.downloadHistory = []
                hardware.uploadHistory = []
            }
            if (data.connected) {
                hardware.downloadHistory = [...hardware.downloadHistory, data.downloadRate].slice(-60)
                hardware.uploadHistory = [...hardware.uploadHistory, data.uploadRate].slice(-60)
            }
        }
    }

    Connections {
        target: hardware.Window.window
        function onVisibleChanged() {
            if (!hardware.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible && !popup.pinned) hardware.placePopup() }
        function onYChanged() { if (popup.visible && !popup.pinned) hardware.placePopup() }
    }

    Grid {
        id: barStats

        columns: Math.max(1, hardware.shownIndicators.length)
        height: parent.height
        spacing: 8

        Repeater {
            id: indicators
            model: hardware.shownIndicators
            delegate: Item {
                id: stat

                required property string modelData
                required property int index
                readonly property bool showText: hardware.indicatorLayout.labels[modelData]
                readonly property bool compact: showText
                    && modelData === "network" && hardware.preferences.networkMode === "compact"
                readonly property var groups: hardware.indicatorLayout.groups
                readonly property bool isolatedClassicNetwork: !hardware.pills && modelData === "network"
                    && hardware.shownIndicators.every(key => key === "network" || groups[key] !== groups.network)
                    && hardware.shownIndicators.length > 1
                readonly property int before: isolatedClassicNetwork ? 6 : hardware.pills && index > 0
                    && groups[hardware.shownIndicators[index - 1]] !== groups[modelData] ? barStats.spacing : 0
                readonly property int after: isolatedClassicNetwork ? 6 : 0
                readonly property string value: hardware.indicatorValue(modelData)
                readonly property bool disk: modelData === "disk"
                readonly property color ink: disk ? hardware.diskInk : hardware.theme.colors.accent
                readonly property int iconSize: disk ? Math.round(hardware.driveSettings.iconSize * 5 / 6)
                    : hardware.theme.bar.iconFont.pixelSize - (modelData === "cpu" ? 1 : modelData === "ram" ? 2 : 0)

                width: before + indicator.implicitWidth + after
                height: barStats.height
                activeFocusOnTab: true
                Accessible.role: Accessible.Button
                Accessible.name: disk
                    ? [hardware.indicatorTitles.disk, value, hardware.diskSummary].filter(part => part !== "").join(", ")
                    : `${hardware.indicatorTitles[modelData]}, ${value}`
                Accessible.onPressAction: open(true)
                Keys.onReturnPressed: open(true)
                Keys.onEnterPressed: open(true)
                Keys.onSpacePressed: open(true)

                function open(keyboard: bool) {
                    hardware.openSection(disk ? "disks" : modelData, keyboard)
                }

                Row {
                    id: indicator
                    x: stat.before
                    height: stat.height
                    spacing: stat.modelData === "network" ? 6 : stat.disk ? 4 : 3

                    HardwareIcon {
                        visible: !stat.compact
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: stat.disk || stat.modelData === "cpu" ? 1 : 0
                        indicatorKey: stat.modelData
                        ink: statHover.color
                        size: stat.iconSize

                        BarIconHover {
                            id: statHover
                            theme: hardware.theme
                            baseColor: stat.ink
                            hovered: statArea.containsMouse
                        }
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: stat.showText && text !== ""
                        text: stat.compact ? stat.value.replace("  ↑", "\n↑") : stat.value
                        textFormat: Text.PlainText
                        color: statHover.color
                        font: stat.compact ? Qt.font({ family: hardware.theme.bar.font.family,
                            weight: hardware.theme.bar.font.weight, pixelSize: 10 })
                            : stat.disk ? hardware.driveSettings.font : hardware.theme.bar.font
                        lineHeightMode: stat.compact ? Text.FixedHeight : Text.ProportionalHeight
                        lineHeight: stat.compact ? 12 : 1
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 3
                    anchors.bottomMargin: 3
                    radius: height / 2
                    visible: stat.activeFocus && hardware.Window.active
                    color: "transparent"
                    border.color: hardware.theme.colors.text
                    border.width: 1
                }

                MouseArea {
                    id: statArea

                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            stat.open(false)
                        else if (stat.disk)
                            hardware.openVolume(hardware.barVolume?.letter ?? "")
                        else if (stat.modelData === "cpu" && hardware.cpuTemperatureMode)
                            hardware.showCpuTemperatureRange = !hardware.showCpuTemperatureRange
                        else if (stat.modelData === "gpu" && hardware.gpuTemperatureMode)
                            hardware.showGpuTemperatureRange = !hardware.showGpuTemperatureRange
                        else
                            hardware.showAlternate = !hardware.showAlternate
                    }
                }

                BarInfoToolTip {
                    bar: hardware.bar
                    anchorItem: stat
                    hoverRequested: statArea.containsMouse && !statArea.pressed && !popup.visible
                    tonalDetail: true
                    badgeTone: stat.ink
                    readonly property string caption: stat.disk && hardware.barVolume ? DriveLogic.volumeName(hardware.barVolume)
                        : stat.modelData === "network" && network.data.adapterName ? network.data.adapterName
                        : hardware.indicatorTitles[stat.modelData]
                    text: !stat.showText && stat.modelData !== "network" && stat.value
                        ? `${caption} · ${stat.value}` : caption
                    detail: hardware.indicatorDetail(stat.modelData)
                    onOpened: if (stat.modelData === "cpu") cpuSensorsReader.read()
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        anchors.leftMargin: -3
        anchors.rightMargin: -3
        visible: hardware.activeFocus && hardware.Window.active
        color: "transparent"
        radius: height / 2
        border.color: hardware.theme.colors.text
        border.width: 1
    }

    component PanelButton: Button {
        id: control

        property string glyph: ""
        property color glyphInk: hardware.theme.colors.text
        implicitHeight: 34
        implicitWidth: Math.max(34, implicitContentWidth + leftPadding + rightPadding)
        leftPadding: text ? 10 : 0
        rightPadding: leftPadding
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.60

        background: Rectangle {
            radius: height / 2
            color: control.hovered || control.down ? hardware.theme.colors.controlHover
                : hardware.theme.colors.card
            border.width: control.visualFocus ? 1 : 0
            border.color: hardware.theme.colors.accent
        }
        contentItem: RowLayout {
            spacing: 6
            HardwareIcon {
                visible: control.glyph !== ""
                Layout.alignment: control.text ? Qt.AlignVCenter : Qt.AlignCenter
                glyph: control.glyph
                ink: control.glyphInk
                size: 16
            }
            Text {
                Layout.fillWidth: true
                visible: control.text !== ""
                text: control.text
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: hardware.theme.colors.text
                font: hardware.theme.popup.font
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component HardwareIcon: IndicatorIcon {
        theme: hardware.theme
        diskFont: hardware.driveSettings.iconFont
        glyphs: hardware.indicatorGlyphs
    }

    component MetricGrid: GridLayout {
        id: grid

        required property var entries
        Layout.fillWidth: true
        columns: 2
        uniformCellWidths: true
        columnSpacing: 10
        rowSpacing: 2

        Repeater {
            model: grid.entries.length
            delegate: ColumnLayout {
                id: metric

                required property int index
                readonly property var entry: grid.entries[index]

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1

                PanelText {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate(metric.entry.key)
                    color: metric.entry.tone ?? hardware.theme.colors.textSecondary
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }

                PanelText {
                    Layout.fillWidth: true
                    text: metric.entry.value
                    color: hardware.theme.colors.text
                    font.pixelSize: metric.entry.primary ? 14 : hardware.theme.popup.font.pixelSize
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }
            }
        }
    }

    component PanelText: Text {
        color: hardware.theme.colors.text
        font: hardware.theme.popup.font
        textFormat: Text.PlainText
    }

    component SummaryTile: Button {
        id: tile

        required property string section
        required property string title
        required property color tone
        property string subtitle: ""
        property real usage: NaN
        property list<real> history: []
        property var metrics: []
        readonly property bool isNetwork: section === "network"
        readonly property color tintBase: hardware.theme.colors.card
        readonly property bool chartActive: visible && popup.visible && popup.isOverview
        readonly property bool hasReading: isNetwork ? hardware.networkRatesAvailable : Number.isFinite(usage)
        readonly property string usageText: Number.isFinite(usage) ? hardware.percent(usage) : ""
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 0
        implicitHeight: Math.max(132, implicitContentHeight + topPadding + bottomPadding)
        leftPadding: 11
        rightPadding: leftPadding
        topPadding: 6
        bottomPadding: 6
        Accessible.name: ColorSchemes.translate("hardware.openDetails").arg(popup.pageTitles[section])
        Accessible.description: hasReading
            ? [subtitle, usageText, ...metrics.map(metric => `${ColorSchemes.translate(metric.key)}: ${metric.value}`)]
                .filter(part => part !== "").join(", ")
            : [subtitle, hardware.unavailable].filter(part => part !== "").join(", ")
        onClicked: {
            const keyboard = visualFocus
            popup.showDetails(section, keyboard)
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        InternalToolTip {
            theme: hardware.theme
            requested: tile.hovered && tileSubtitle.truncated
            text: tile.subtitle
            delay: 500
        }

        background: Rectangle {
            radius: 16
            color: Qt.tint(tile.tintBase, Qt.alpha(tile.tone, tile.down ? 0.24 : tile.hovered ? 0.16 : 0.09))
            border.width: tile.visualFocus ? 1 : 0
            border.color: hardware.theme.colors.accent
        }

        contentItem: ColumnLayout {
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                Layout.minimumHeight: usageRing.implicitHeight
                spacing: 8

                Rectangle {
                    implicitWidth: 31
                    implicitHeight: implicitWidth
                    radius: 9
                    color: Qt.tint(tile.tintBase, Qt.alpha(tile.tone, 0.24))
                    HardwareIcon {
                        anchors.centerIn: parent
                        indicatorKey: tile.section
                        ink: tile.tone
                        size: 19
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0
                    PanelText {
                        Layout.fillWidth: true
                        text: tile.title
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PanelText {
                        id: tileSubtitle

                        Layout.fillWidth: true
                        visible: text !== ""
                        text: tile.subtitle
                        color: hardware.theme.colors.textSecondary
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
                Item {
                    id: usageRing

                    visible: tile.usageText !== ""
                    implicitWidth: 42
                    implicitHeight: implicitWidth
                    readonly property real strokeWidth: 3.4
                    readonly property real radius: (implicitWidth - strokeWidth) / 2 - 1

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: Qt.tint(tile.tintBase, Qt.alpha(tile.tone, 0.24))
                            strokeWidth: usageRing.strokeWidth
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: usageRing.width / 2
                                centerY: usageRing.height / 2
                                radiusX: usageRing.radius
                                radiusY: radiusX
                                startAngle: 135
                                sweepAngle: 270
                            }
                        }
                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: tile.usage > 0 ? tile.tone : "transparent"
                            strokeWidth: usageRing.strokeWidth
                            capStyle: ShapePath.RoundCap
                            PathAngleArc {
                                centerX: usageRing.width / 2
                                centerY: usageRing.height / 2
                                radiusX: usageRing.radius
                                radiusY: radiusX
                                startAngle: 135
                                sweepAngle: tile.usage > 0 ? 2.7 * Math.min(100, tile.usage) : 0
                            }
                        }
                    }
                    PanelText {
                        anchors.fill: parent
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: tile.usageText
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }
            }

            MetricGrid {
                visible: tile.hasReading
                entries: tile.metrics
            }

            Item {
                id: chartArea
                visible: tile.hasReading
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 17
                Layout.preferredHeight: 17
                readonly property var sent: tile.isNetwork ? hardware.uploadHistory.slice(-24) : []
                readonly property real peak: tile.isNetwork ? Math.max(1, ...tile.history, ...sent) * 1.12 : 100

                PerformanceGraph {
                    anchors.fill: parent
                    active: visible && tile.chartActive
                    samples: tile.history
                    maximum: chartArea.peak
                    ink: tile.tone
                    showGrid: false
                    stretchHistory: true
                }

                PerformanceGraph {
                    anchors.fill: parent
                    visible: tile.isNetwork
                    active: visible && tile.chartActive
                    samples: chartArea.sent
                    maximum: chartArea.peak
                    ink: hardware.settings.uploadColor
                    showGrid: false
                    filled: false
                    stretchHistory: true
                }
            }

            PanelText {
                visible: !tile.hasReading
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: Text.AlignVCenter
                text: hardware.unavailable
                color: hardware.theme.colors.textSecondary
                wrapMode: Text.Wrap
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: headingText

        property real reveal: 0
        property string page: "overview"
        property bool direct: false
        readonly property bool isOverview: page === "overview"
        readonly property bool wide: width >= 435
        readonly property var pageTitles: ({
            overview: hardware.title,
            cpu: hardware.indicatorTitles.cpu, gpu: "GPU",
            ram: ColorSchemes.translate("memory.memory"),
            network: hardware.indicatorTitles.network,
            disks: ColorSchemes.translate("hardware.disks")
        })
        readonly property int screenHeight: Math.min(hardware.Screen.height, hardware.Screen.desktopAvailableHeight)
        readonly property int viewportLimit: Math.max(100, screenHeight
            - hardware.height - hardware.theme.popup.gap - 16)

        function showDetails(section: string, keyboard: bool): void {
            direct = false
            page = section
            if (keyboard)
                backButton.forceActiveFocus(Qt.TabFocusReason)
        }

        objectName: "menu"
        title: hardware.title
        width: Math.min(isOverview ? hardware.settings.popupWidth : 360, hardware.Screen.width - 16)
        height: Math.min(670, viewportLimit, Math.ceil(popupLayout.implicitHeight + 2 * popupLayout.anchors.margins))
        anchor: hardware
        font: hardware.theme.popup.font
        theme: hardware.theme
        backdropItem: null
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: hardware.theme.popup.openDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: hardware.theme.popup.closeDuration; easing.type: Easing.InCubic }
        onWidthChanged: {
            if (!visible || manuallyPositioned)
                return
            if (!pinned)
                hardware.placePopup()
            else
                x = Math.min(x, hardware.Screen.virtualX + hardware.Screen.width - width - 8)
        }
        onHeightChanged: {
            if (!visible || manuallyPositioned)
                return
            if (!pinned)
                hardware.placePopup()
            else
                y = Math.min(y, hardware.Screen.virtualY + screenHeight - height - 8)
        }
        onPageChanged: viewport.contentY = 0
        onVisibleChanged: {
            if (!visible) {
                if (!hardware.watchBarCpuTemperature)
                    hardware.cpuTemperature = NaN
                reveal = 0
                viewport.contentY = 0
                page = "overview"
            }
        }

        PanelSurface {
            progress: popup.reveal
            anchors.fill: parent
            radius: (hardware.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 26
            color: ColorSchemes.popupSurface(Qt.alpha(hardware.theme.popup.background, 1))
            border.width: (hardware.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: hardware.theme.popup.border

            ColumnLayout {
                id: popupLayout
                anchors.fill: parent
                anchors.margins: 12
                spacing: 9

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 3
                    spacing: 8

                    PanelButton {
                        id: backButton
                        glyphInk: hardware.theme.colors.accent
                        visible: !popup.isOverview
                        glyph: popup.direct ? "\ue871" : "\ue5c4"
                        Accessible.name: ColorSchemes.translate(popup.direct ? "hardware.overview" : "hardware.backToOverview")
                        onClicked: popup.page = "overview"
                    }
                    PanelText {
                        id: headingText
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        text: popup.pageTitles[popup.page]
                        font.pixelSize: popup.wide ? 23 : 18
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PopupPinButton {
                        panelWindow: popup
                    }
                }

                Flickable {
                    id: viewport

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredHeight: contentHeight
                    contentWidth: width
                    contentHeight: cards.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }

                    function ensureVisible(item: Item): void {
                        const y = item.mapToItem(cards, 0, 0).y
                        const offset = y < contentY || item.height > height ? y
                            : Math.max(contentY, y + item.height - height)
                        contentY = Math.max(0, Math.min(contentHeight - height, offset))
                    }

                    Connections {
                        target: viewport.Window.window
                        function onActiveFocusItemChanged() {
                            const focused = viewport.Window.window.activeFocusItem
                            for (let item = focused; item; item = item.parent) {
                                if (item !== cards)
                                    continue
                                viewport.ensureVisible(focused)
                                break
                            }
                        }
                    }

                    ColumnLayout {
                        id: cards

                        width: Math.max(0, viewport.width - 7)
                        spacing: 7

                        PanelContentLoader {
                            panelVisible: popup.visible && popup.isOverview
                            visible: panelVisible
                            onPanelVisibleChanged: if (panelVisible) active = true
                            Layout.fillWidth: true
                            sourceComponent: Overview {}
                        }

                        component Overview: ColumnLayout {
                            spacing: 8

                            GridLayout {
                                Layout.fillWidth: true
                                // Keep the width after column spacing divisible by two.
                                Layout.rightMargin: (Math.floor(cards.width) - columnSpacing) % 2
                                columns: 2
                                uniformCellWidths: true
                                uniformCellHeights: true
                                columnSpacing: 8
                                rowSpacing: 8

                                SummaryTile {
                                    section: "cpu"
                                    title: popup.pageTitles.cpu
                                    subtitle: HardwareInventory.cpuName || ColorSchemes.translate("cpu.processor")
                                    tone: hardware.theme.colors.accent
                                    usage: hardware.cpuHistory.length > 0 ? cpu.data.percent.total : NaN
                                    history: chartActive ? hardware.cpuHistory.slice(-24) : []
                                    metrics: [
                                        { key: "cpu.currentFrequency", value: cpu.data.freq.current > 0
                                            ? hardware.frequency(cpu.data.freq.current) : "" },
                                        { key: "weather.temperature", value: Number.isFinite(hardware.cpuTemperature)
                                            ? hardware.temperature(hardware.cpuTemperature) : "" },
                                        { key: "cpu.physicalCores", value: hardware.number(cpu.data.cores.physical, 0) },
                                        { key: "cpu.logicalCores", value: hardware.number(cpu.data.cores.total, 0) }
                                    ].filter(metric => metric.value !== "")
                                }

                                SummaryTile {
                                    section: "gpu"
                                    title: popup.pageTitles.gpu
                                    subtitle: gpu.available ? (gpu.data.name ?? "").replace(/^NVIDIA GeForce /, "") : ""
                                    tone: hardware.settings.gpuColor
                                    usage: gpu.available ? gpu.data.utilization : NaN
                                    history: chartActive ? hardware.gpuHistory.slice(-24) : []
                                    metrics: !gpu.available ? [] : [
                                        { key: "weather.temperature", value: gpu.data.temp > 0 ? hardware.temperature(gpu.data.temp) : "" },
                                        { key: "hardware.videoMemory", value: gpu.data.mem_total > 0
                                            ? hardware.amount(gpu.data.mem_used) : "" },
                                        { key: "hardware.powerDraw", value: gpu.data.power_draw > 0
                                            ? ColorSchemes.translate("hardware.watts").arg(hardware.number(gpu.data.power_draw, 1)) : "" },
                                        { key: "hardware.fan", value: gpu.data.fan_speed > 0 ? hardware.percent(gpu.data.fan_speed) : "" }
                                    ].filter(metric => metric.value !== "")
                                }

                                SummaryTile {
                                    section: "ram"
                                    title: hardware.indicatorTitles.ram
                                    subtitle: ram.data.virtual.total > 0
                                        ? ColorSchemes.translate("hardware.installedMemory").arg(hardware.amount(ram.data.virtual.total)) : ""
                                    tone: hardware.settings.cpuColor
                                    usage: ram.data.virtual.total > 0 ? ram.data.virtual.percent : NaN
                                    history: chartActive ? hardware.ramHistory.slice(-24) : []
                                    metrics: [
                                        { key: "hardware.inUse", value: hardware.amount(ram.data.virtual.used) },
                                        { key: "memory.available", value: hardware.amount(ram.data.virtual.available) },
                                        { key: "memory.cached", value: hardware.amount(ram.data.cached_bytes) },
                                        { key: "memory.swapInUse", value: hardware.usage(ram.data.swap.used, ram.data.swap.total) }
                                    ]
                                }

                                SummaryTile {
                                    section: "network"
                                    title: popup.pageTitles.network
                                    subtitle: network.data.adapterName
                                    tone: hardware.theme.colors.success
                                    history: hardware.downloadHistory.slice(-24)
                                    metrics: hardware.networkRatesAvailable ? [
                                        { key: "hardware.download", value: hardware.speed(network.data.downloadRate), tone: tone, primary: true },
                                        { key: "hardware.upload", value: hardware.speed(network.data.uploadRate), tone: hardware.settings.uploadColor, primary: true },
                                        { key: "hardware.peak", value: hardware.speed(hardware.networkPeak) }
                                    ] : []
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: summary.implicitHeight + 14
                                radius: 16
                                color: hardware.theme.colors.card

                                ColumnLayout {
                                    id: summary
                                    anchors.fill: parent
                                    anchors.margins: 7
                                    spacing: 4

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 7
                                        Layout.rightMargin: 7

                                        HardwareIcon {
                                            glyph: hardware.driveSettings.icons.drive
                                            glyphFont: hardware.driveSettings.iconFont
                                            ink: hardware.theme.colors.accent
                                            size: 18
                                        }
                                        PanelText {
                                            Layout.fillWidth: true
                                            text: ColorSchemes.translate("format.dotSeparated")
                                                .arg(ColorSchemes.translate("hardware.disks")).arg(hardware.overviewDisks.length)
                                            font.weight: Font.DemiBold
                                        }
                                    }
                                    LoadingLine {
                                        Layout.fillWidth: true
                                        running: popup.visible && popup.isOverview && HardwareInventory.readingDisks
                                        trackColor: hardware.driveSettings.popupDividerColor
                                    }

                                    Repeater {
                                        model: popup.isOverview ? hardware.overviewDisks.length : 0

                                        delegate: DriveUi.DiskCard {
                                            required property int index
                                            Layout.fillWidth: true
                                            disk: hardware.overviewDisks[index]
                                            settings: hardware.driveSettings
                                            theme: hardware.theme
                                            compact: true
                                            detailsLabel: ColorSchemes.translate("hardware.openDiskList").arg(DriveLogic.volumeName(disk))
                                            onOpenDetails: keyboard => popup.showDetails("disks", keyboard)
                                            onOpenVolume: letter => hardware.openVolume(letter)
                                        }
                                    }
                                    PanelText {
                                        Layout.fillWidth: true
                                        Layout.margins: 5
                                        visible: hardware.diskReport.disks.length === 0
                                        text: ColorSchemes.translate(HardwareInventory.readingDisks ? "drives.reading" : "drives.empty")
                                        color: hardware.theme.colors.textSecondary
                                        wrapMode: Text.Wrap
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            visible: popup.page === "disks"
                            Layout.fillWidth: true
                            spacing: hardware.driveSettings.rowSpacing

                            LoadingLine {
                                Layout.fillWidth: true
                                running: HardwareInventory.readingDisks
                                trackColor: hardware.driveSettings.popupDividerColor
                            }

                            Repeater {
                                model: popup.page === "disks" ? hardware.overviewDisks.length : 0

                                delegate: DriveUi.DiskCard {
                                    required property int index
                                    readonly property string identity: disk?.letter ?? ""
                                    onIdentityChanged: expanded = false

                                    Layout.fillWidth: true
                                    disk: hardware.overviewDisks[index]
                                    expandable: true
                                    settings: hardware.driveSettings
                                    theme: hardware.theme
                                    onOpenVolume: letter => hardware.openVolume(letter)
                                }
                            }

                            PanelText {
                                Layout.fillWidth: true
                                Layout.margins: 5
                                visible: hardware.diskReport.disks.length === 0
                                text: ColorSchemes.translate(HardwareInventory.readingDisks ? "drives.reading" : "drives.empty")
                                color: hardware.theme.colors.textSecondary
                                wrapMode: Text.Wrap
                            }
                        }

                        Loader {
                            Layout.fillWidth: true
                            active: popup.visible
                            visible: status === Loader.Ready
                            sourceComponent: popup.page === "cpu" ? cpuDetails
                                : popup.page === "gpu" ? gpuDetails : popup.page === "ram" ? ramDetails : null

                            Component {
                                id: cpuDetails
                                PerformanceDetails {
                                    host: hardware
                                    section: "cpu"
                                    stats: cpu.data
                                    available: hardware.cpuHistory.length > 0
                                }
                            }
                            Component {
                                id: gpuDetails
                                PerformanceDetails {
                                    host: hardware
                                    section: "gpu"
                                    stats: gpu.data
                                    available: gpu.available
                                }
                            }
                            Component {
                                id: ramDetails
                                PerformanceDetails {
                                    host: hardware
                                    section: "ram"
                                    stats: ram.data
                                    available: ram.data.virtual.total > 0
                                }
                            }
                        }

                        Loader {
                            Layout.fillWidth: true
                            active: popup.visible && popup.page === "network"
                            visible: active
                            sourceComponent: NetworkDetails {
                                hardware: popup.anchor
                                monitor: network
                            }
                        }

                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: hardware.theme.colors.divider
                    visible: hardware.cpuPage || popup.page === "network" || popup.page === "disks"
                }

                RowLayout {
                    visible: hardware.cpuPage || popup.page === "network" || popup.page === "disks"
                    Layout.fillWidth: true
                    spacing: 5
                    HardwareIcon {
                        glyph: "\ue88e"
                        glyphFont: hardware.theme.popup.iconFont
                        ink: hardware.cpuPage && Number.isFinite(hardware.cpuTemperature) ? hardware.theme.colors.success : hardware.theme.colors.textSecondary
                        size: 14
                    }
                    PanelText {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate(popup.page === "network" ? "hardware.historySource"
                            : popup.page === "disks" ? "drives.source"
                            : Number.isFinite(hardware.cpuTemperature) ? "hardware.sensorsOnline" : "hardware.sensorsOffline")
                        font.pixelSize: 11
                        wrapMode: Text.Wrap
                        color: hardware.theme.colors.textSecondary
                    }
                    PanelButton {
                        visible: popup.page !== "disks"
                        implicitHeight: 28
                        glyph: "\ue5d5"
                        Accessible.name: ColorSchemes.translate(popup.page === "network" ? "hardware.historyRefresh" : "hardware.refreshSensors")
                        onClicked: {
                            if (popup.page === "network") {
                                network.refresh()
                                return
                            }
                            cpuSensorsReader.read()
                        }
                    }
                }
            }
        }
    }
}
