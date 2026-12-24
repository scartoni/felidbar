pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Yasb.Bar as YasbBar
import "../themes" as Themes
import "../themes/ColorSchemes"
import "TopBarConfig.js" as BarConfig

TopBarServices {
    id: classicBar

    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    readonly property bool pillFormat: ColorSchemes.options.barFormat === "pills"
    // Reserve room for the end controls before the native slots reach their minimum widths.
    readonly property bool compactLabels: width < 1280
    readonly property bool iconsOnlyWeather: compactLabels && width < 1024
    readonly property bool compactWindow: width < 1500
    readonly property int pillHeight: 26
    readonly property int compactPairInset: 4
    readonly property real surfaceOpacity: ColorSchemes.options.barOpacity / 100
    readonly property color capsuleFill: Qt.tint(theme.bar.background, Qt.alpha(theme.colors.accent, 0.16))
    readonly property color capsuleColor: felidbarTheme?.barSurface(capsuleFill) ?? capsuleFill
    readonly property real screenX: Screen.virtualX
    readonly property real screenY: Screen.virtualY
    readonly property real barScreenX: (Window.window?.x ?? screenX) + x
    readonly property real barScreenY: (Window.window?.y ?? screenY) + y
    readonly property bool topGap: barScreenY > screenY
    readonly property bool rightGap: barScreenX + width < screenX + Screen.width
    readonly property bool bottomGap: barScreenY + height < screenY + Screen.height
    readonly property bool leftGap: barScreenX > screenX
    // Padding affects implicit size while YASB fits the bar to its monitor.
    property bool insetGroups: false
    Binding on insetGroups {
        delayed: true
        value: ColorSchemes.options.autoBarGroupInset && classicBar.leftGap && classicBar.rightGap
    }

    contextMenu: Component {
        TopBarMenu {}
    }

    color: Qt.alpha(theme.bar.background, surfaceOpacity)
    radius: leftGap && rightGap ? ColorSchemes.floatingBarRadius : ColorSchemes.options.barRadius
    leftPadding: insetGroups ? 6 : pillFormat ? 4 : 0
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: topPadding
    spacing: 12
    leftSlot.spacing: pillFormat ? 14 : 10
    centerSlot.spacing: pillFormat ? 14 : 7
    rightSlot.spacing: pillFormat ? 16 : 10
    // A temporary name leaves the native repeater empty while the preview supplies that slot.
    leftSlot.name: widgetPreview?.[0] ? "preview-left" : "left"
    centerSlot.name: widgetPreview?.[1] ? "preview-center" : "center"
    rightSlot.name: widgetPreview?.[2] ? "preview-right" : "right"

    readonly property var pillLinks: appearance?.linkPreview ?? ColorSchemes.options.pillLinks

    endBellLoader: {
        let bell = null
        const entries = rightSlot.content.children
        for (let i = entries.length - 1; i >= 0; --i) {
            const loader = entries[i] as Loader
            if (!loader || !loader.visible)
                continue
            const name = BarConfig.preferenceKey(loader.modelData.name)
            // The bell's width depends on this binding. Only measure its neighbors.
            if (!bell && name === "Notifications") {
                bell = loader
                if (!pillFormat)
                    break
                continue
            }
            if (loader.width <= 0)
                continue
            return bell && !BarConfig.linked(name, "Notifications", pillLinks) ? bell : null
        }
        return bell
    }
    readonly property var widgetText: BarConfig.widgetText(
        appearance?.widgetEditor.textPreview ?? ColorSchemes.options.widgetText ?? {})

    component WidgetPreview: Repeater {
        id: preview

        required property YasbBar.WidgetSlot slot
        parent: slot.content

        delegate: Loader {
            required property var modelData
            readonly property bool widgetPreviewOnly: true

            width: Math.ceil(implicitWidth)
            height: preview.slot.height
            asynchronous: true
            visible: status === Loader.Ready
            ContextMenu.onRequested: {}
            Component.onCompleted: setSource(modelData.url, { bar: classicBar })
            onStatusChanged: {
                if (status === Loader.Error)
                    console.warn(`Widget "${modelData.name}" failed to load in the preview from ${modelData.url}`)
            }
        }
    }

    WidgetPreview { slot: classicBar.leftSlot; model: classicBar.widgetPreview?.[0] ?? [] }
    WidgetPreview { slot: classicBar.centerSlot; model: classicBar.widgetPreview?.[1] ?? [] }
    WidgetPreview { slot: classicBar.rightSlot; model: classicBar.widgetPreview?.[2] ?? [] }

    // Keep the shared bar and Felidbar glyphs intact. Only adapt Settings
    // instances inheriting the bar theme, never a widget's own custom theme.
    property Themes.FelidbarTheme addonTheme: null
    Component {
        id: addonThemeComponent
        Themes.FelidbarTheme {
            bar.iconFont: windowsTheme.bar.iconFont
            popup.iconFont: windowsTheme.popup.iconFont
        }
    }
    component AddonSettings: Instantiator {
        required property YasbBar.WidgetSlot slot
        required property int group
        active: (classicBar.widgetPreview?.[group] ?? slot.widgets).some(widget => BarConfig.externalId(widget.name))
        model: slot.content.children
        delegate: QtObject {
            required property var modelData
            readonly property Loader loader: modelData as Loader
            readonly property var widget: loader?.item
            function adapt() {
                if (!widget || !BarConfig.externalId(loader.modelData.name) || widget.settings?.theme !== classicBar.theme)
                    return
                if (!classicBar.addonTheme)
                    classicBar.addonTheme = addonThemeComponent.createObject(classicBar)
                widget.settings.theme = classicBar.addonTheme
            }
            Component.onCompleted: adapt()
            onWidgetChanged: if (widget) adapt()
        }
    }
    AddonSettings { slot: classicBar.leftSlot; group: 0 }
    AddonSettings { slot: classicBar.centerSlot; group: 1 }
    AddonSettings { slot: classicBar.rightSlot; group: 2 }

    component SlotSurface: Rectangle {
        required property YasbBar.WidgetSlot slot

        readonly property int inset: 8
        readonly property real length: slot.contentLength
        property bool flushStart: false
        property bool flushEnd: false
        readonly property int leadingInset: flushStart ? 0 : inset
        readonly property int trailingInset: flushEnd ? 0 : inset

        parent: classicBar.background
        visible: !classicBar.pillFormat && length > 0
        opacity: classicBar.surfaceOpacity
        x: classicBar.leftPadding + slot.x + slot.contentStart - leadingInset
        y: 4
        width: length + leadingInset + trailingInset
        height: classicBar.height - 8
        radius: Math.min(width, height) / 2
        readonly property real outerRadius: classicBar.insetGroups ? radius : Math.min(classicBar.radius, radius)
        topLeftRadius: flushStart ? outerRadius : radius
        topRightRadius: flushEnd ? outerRadius : radius
        bottomLeftRadius: flushStart ? outerRadius : radius
        bottomRightRadius: flushEnd ? outerRadius : radius
        color: classicBar.capsuleColor
    }

    SlotSurface {
        slot: classicBar.leftSlot
        flushStart: true
    }
    SlotSurface {
        slot: classicBar.centerSlot
    }
    SlotSurface {
        slot: classicBar.rightSlot
        flushEnd: true
    }

    // Translate the loader, leaving the widget's own position and transforms intact.
    component PillPlacement: Instantiator {
        id: placements
        required property PillSurfaces surfaces
        active: classicBar.pillFormat
        model: surfaces.slot.content.children
        delegate: Translate {
            id: placement
            required property var modelData
            readonly property Loader loader: modelData as Loader
            x: displacement
            readonly property real displacement: {
                if (classicBar.pillFormat && loader) {
                    for (const span of placements.surfaces.model) {
                        const index = span.members.indexOf(loader)
                        if (index >= 0)
                            return span.shift + span.offsets[index]
                    }
                }
                return 0
            }
            Component.onCompleted: {
                if (loader)
                    loader.transform.push(placement)
            }
        }
    }

    component PillSurfaces: Repeater {
        id: pills

        required property YasbBar.WidgetSlot slot
        readonly property int inset: Math.min(slot === classicBar.rightSlot ? 6 : 5,
            Math.max(0, Math.floor((slot.spacing - 2) / 2)))
        parent: classicBar.background
        model: classicBar.pillFormat ? spans() : []

        function spans(): var {
            const result = []
            let current = null
            let controlEnd
            let custom = false
            // Both the native slot and the live preview use the same primary axis.
            for (const child of slot.content.children) {
                const loader = child as Loader
                if (!loader || !loader.visible)
                    continue
                const start = loader.x
                const length = loader.width
                if (length <= 0)
                    continue
                const end = start + length
                const name = BarConfig.preferenceKey(loader.modelData.name)
                if (name === "ControlCenter" || name === "PowerMenu"
                        || loader === classicBar.endBellLoader) {
                    if (name === "ControlCenter")
                        controlEnd = end
                    current = null
                    continue
                }
                if (current && BarConfig.linked(current.last, name, classicBar.pillLinks)) {
                    const key = BarConfig.linkKey(current.last, name)
                    custom = custom || classicBar.pillLinks.includes(key)
                    const inset = Math.min(classicBar.compactPairInset, pills.inset)
                    current.start += inset
                    current.trim += inset
                    current.end = end - current.trim
                    current.members.push(loader)
                    current.offsets.push(-2 * current.trim)
                    current.last = name
                } else {
                    current = { last: name, start, end, trim: 0, shift: 0, members: [loader], offsets: [0] }
                    result.push(current)
                }
            }
            for (const span of result)
                span.offsets = span.offsets.map(offset => offset + span.trim)
            if (slot === classicBar.leftSlot && controlEnd !== undefined) {
                let next = controlEnd + slot.spacing - inset
                for (const span of result) {
                    span.shift = next - span.start
                    next = span.end + span.shift + slot.spacing
                }
            } else if (slot === classicBar.rightSlot || custom) {
                // Keep the right edge fixed even when default audio links trim a pill.
                const total = result.reduce((sum, span) => sum + span.trim, 0)
                let shift = slot === classicBar.rightSlot ? 2 * total : total
                for (const span of result) {
                    span.shift = shift - span.trim
                    shift -= 2 * span.trim
                }
            }
            // Split only the background; the native loader keeps one placement and hit area.
            const surfaces = []
            for (const span of result) {
                let start = span.start
                for (let i = 0; i < span.members.length; ++i) {
                    const loader = span.members[i]
                    if (BarConfig.preferenceKey(loader.modelData.name) !== "HardwareMonitor")
                        continue
                    const origin = loader.x + span.offsets[i]
                    for (const gap of loader.item?.pillBreaks ?? []) {
                        surfaces.push(Object.assign({}, span, { start, end: origin + gap.end }))
                        start = origin + gap.start
                    }
                }
                surfaces.push(start === span.start ? span : Object.assign({}, span, { start }))
            }
            return surfaces
        }

        delegate: Rectangle {
            required property var modelData
            readonly property real shift: modelData.shift ?? 0

            readonly property real start: pills.slot.contentStart + modelData.start + shift - pills.inset
            readonly property real length: modelData.end - modelData.start + 2 * pills.inset
            x: classicBar.leftPadding + pills.slot.x + start
            y: Math.round((classicBar.height - height) / 2)
            width: length
            height: classicBar.pillHeight
            radius: Math.min(width, height) / 2
            color: classicBar.capsuleColor
            opacity: classicBar.surfaceOpacity
        }
    }

    PillSurfaces { id: leftPills; slot: classicBar.leftSlot }
    PillSurfaces { id: centerPills; slot: classicBar.centerSlot }
    PillSurfaces { id: rightPills; slot: classicBar.rightSlot }
    PillPlacement { surfaces: leftPills }
    PillPlacement { surfaces: centerPills }
    PillPlacement { surfaces: rightPills }

    Shape {
        id: outline

        parent: classicBar.background
        anchors.fill: parent
        visible: ColorSchemes.options.barOutline
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeWidth: 1
            strokeColor: classicBar.theme.bar.border
            capStyle: ShapePath.FlatCap

            PathSvg {
                path: {
                    const start = 0.5
                    const right = outline.width - start
                    const bottom = outline.height - start
                    const radius = Math.max(0, Math.min(classicBar.radius, outline.width / 2, outline.height / 2) - start)
                    const arc = (x, y) => ` A ${radius} ${radius} 0 0 1 ${x} ${y}`
                    const segments = []
                    if (classicBar.topGap)
                        segments.push(`M ${start + radius} ${start} H ${right - radius}`
                            + (radius && classicBar.rightGap ? arc(right, start + radius) : ""))
                    if (classicBar.rightGap)
                        segments.push(`M ${right} ${start + radius} V ${bottom - radius}`
                            + (radius && classicBar.bottomGap ? arc(right - radius, bottom) : ""))
                    if (classicBar.bottomGap)
                        segments.push(`M ${right - radius} ${bottom} H ${start + radius}`
                            + (radius && classicBar.leftGap ? arc(start, bottom - radius) : ""))
                    if (classicBar.leftGap)
                        segments.push(`M ${start} ${bottom - radius} V ${start + radius}`
                            + (radius && classicBar.topGap ? arc(start + radius, start) : ""))
                    return segments.join(" ")
                }
            }
        }
    }
}
