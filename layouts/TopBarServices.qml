pragma ComponentBehavior: Bound

import QtQuick
import Yasb
import "scartoni.felidbar"
import "../themes/ColorSchemes"
import "../integrations/ShowKeys"

PopupWatchingBar {
    id: services

    readonly property NowPlaying mediaPlayer: NowPlaying {}
    property AppearancePanel appearance: null
    property string appearanceRoute: "colors"
    property point appearancePosition
    property bool appearancePositioned: false
    readonly property var widgetPreview: appearance?.widgetPreview ?? null
    property Item endBellLoader: null
    property PowerPanel powerPanel: null

    function togglePowerMenu(source: Item, keyboard: bool) {
        if (!powerPanel)
            powerPanel = powerComponent.createObject(services) as PowerPanel
        powerPanel?.toggle(source, keyboard)
    }

    function powerUptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return ColorSchemes.translate("power.uptimeDH").arg(days).arg(hours)
        if (hours > 0)
            return ColorSchemes.translate("power.uptimeHMin").arg(hours).arg(minutes)
        return ColorSchemes.translate("power.uptimeMin").arg(minutes)
    }

    Component {
        id: powerComponent
        PowerPanel {
            id: panel
            theme: services.theme
            uptimeText: services.powerUptimeText
            Timer {
                interval: 10000
                running: !panel.opened
                onTriggered: {
                    services.powerPanel = null
                    panel.destroy()
                }
            }
        }
    }

    // YASB starts watching config.yaml after creating the initial bars.
    Component.onCompleted: {
        ShowKeys.attach(services)
        appearance = AppearanceWindows.attach(services, false)
        Qt.callLater(Storage.syncLayout, services.name)
    }

    function openAppearance(area: rect, target = "settings") {
        if (target === "guide") {
            GettingStartedState.attempted = true
            if (GettingStartedState.panel?.visible && GettingStartedState.panel !== appearance) {
                GettingStartedState.panel.raise()
                GettingStartedState.panel.requestActivate()
                return
            }
        }
        if (!appearance) {
            appearance = AppearanceWindows.attach(services, true)
            if (!appearance)
                return
            appearance.route = appearanceRoute
            if (appearancePositioned) {
                appearance.x = appearancePosition.x
                appearance.y = appearancePosition.y
                appearance.positioned = true
            }
        }
        appearance.showForScreen(area, target)
    }

    Timer {
        interval: 400
        running: GettingStartedState.shouldAutoOpen && !GettingStartedState.attempted
            && services.Window.visibility !== Window.Hidden
            && services.Screen.width > 0 && services.Screen.height > 0
            && services.Screen.name === Application.screens[0]?.name
        onTriggered: services.openAppearance(Qt.rect(services.Screen.virtualX, services.Screen.virtualY,
            services.Screen.width, services.Screen.height), "guide")
    }

    Component.onDestruction: {
        ShowKeys.release(services)
        AppearanceWindows.release(services)
    }
}
