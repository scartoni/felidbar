pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import ".." as Layouts

QtObject {
    id: windows

    // YASB creates the replacement layout before disposing of the previous one.
    property var panels: new Map()

    function attach(bar, create: bool) {
        const key = JSON.stringify([bar.name, bar.screenName])
        let view = panels.get(key)
        if (!view && create) {
            view = factory.createObject(windows, { anchor: bar, theme: bar.theme })
            if (view)
                panels.set(key, view)
        }
        if (view && view.anchor !== bar)
            view.anchor = bar
        return view ?? null
    }

    function release(bar) {
        const view = bar.appearance
        if (!view || view.anchor !== bar)
            return
        panels.delete(JSON.stringify([bar.name, bar.screenName]))
        bar.appearance = null
        view.hide()
        view.destroy()
    }

    readonly property Component factory: Component {
        Layouts.AppearancePanel {
            id: appearanceView
            // The bar can be destroyed before the settings window on shutdown.
            Binding {
                target: appearanceView
                property: "theme"
                when: !!appearanceView.anchor
                value: appearanceView.anchor?.theme ?? null
                restoreMode: Binding.RestoreNone
            }
            font: theme.popup.font
            Timer {
                interval: 10000
                running: !appearanceView.visible && !appearanceView.widgetEditor.pendingWidgets
                    && !appearanceView.widgetEditor.widgetsChanged && !appearanceView.systemEditor.modified
                    && !appearanceView.shortcutEditor.applying && !appearanceView.shortcutEditor.modified
                onTriggered: {
                    const bar = appearanceView.anchor
                    if (!bar)
                        return
                    bar.appearanceRoute = appearanceView.route
                    bar.appearancePosition = Qt.point(appearanceView.x, appearanceView.y)
                    bar.appearancePositioned = appearanceView.positioned
                    windows.release(bar)
                }
            }
            function trackGuide() {
                if (visible && guiding)
                    GettingStartedState.panel = appearanceView
                else if (GettingStartedState.panel === appearanceView)
                    GettingStartedState.panel = null
            }
            onVisibleChanged: trackGuide()
            onGuidingChanged: trackGuide()
        }
    }
}
