pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../themes/ColorSchemes"
import "../../components"
import "ForecastMath.js" as ForecastMath

Item {
    id: weather

    component PopupIcons: QtObject {
        property string refresh
    }

    component Settings: QtObject {
        required property Theme theme

        // Widgets with the same id show the same saved place; give a widget its own id for another place
        property string locationId: "weather"
        // metric or imperial
        property string units: ColorSchemes.options.weatherUnits
        // Days in the popup, 1 to 14
        property int forecastDays: 7
        // How often the forecast is fetched, in milliseconds, from 60000 to 86400000
        property int updateInterval: 3600000
        // Whether temperatures are rounded to whole degrees
        property bool hideDecimal: true
        // 24h or 12h
        property string timeFormat: "24h"
        // Label placeholders: {temp}, {feelslike}, {min_temp}, {max_temp}, {humidity}, {pressure}, {precipitation},
        // {precipitation_probability}, {rain_chance}, {snow_chance}, {wind}, {wind_dir}, {cloud}, {uv}, {location},
        // {condition_text}, {is_day}, {sunrise} and {sunset}; empty shows only the picture
        property string label: "{temp}"
        property string alternateLabel: ColorSchemes.translate("weather.alternateLabel")
        property string noLocationLabel: ColorSchemes.translate("weather.setLocation")
        // The place, the sky and today's temperatures when the pointer rests on the widget
        property bool tooltip: true
        // The picture, or glyph, in front of the label
        property bool showIcon: true
        property int iconSize: theme.bar.iconFont.pixelSize
        // Pictures by condition in place of YASB's own SVGs, such as ({ sunnyDay: "sun.png", default: "sky.svg" });
        // a condition left out keeps YASB's. The conditions: sunnyDay, clearNight, cloudyDay, cloudyNight, foggyDay,
        // foggyNight, drizzleDay, drizzleNight, rainyDay, rainyNight, snowyDay, snowyNight, thunderstormDay,
        // thunderstormNight and default
        property var pictures: ({})
        property var glyphs: ({
            sunnyDay: "\ue518", clearNight: "\ue51c",
            cloudyDay: "\uf172", cloudyNight: "\uf174",
            foggyDay: "\ue818", foggyNight: "\ue818",
            drizzleDay: "\uf176", drizzleNight: "\uf176",
            rainyDay: "\uf176", rainyNight: "\uf176",
            snowyDay: "\ue2cd", snowyNight: "\ue2cd",
            thunderstormDay: "\uebdb", thunderstormNight: "\uebdb",
            default: "\uf15c"
        })
        // Hotkey that opens the popup, such as "alt+shift+w"
        property string hotkey: ""
        readonly property int panelInset: 12
        property bool showHourly: true
        // The narrowest an hour gets; the hours share out the rest of the width
        property int hourWidth: 54
        // The days' temperature bars run from cold to warm across the week's coldest and warmest; the hourly graph is cold
        property color coldColor: theme.colors.accent
        property color warmColor: theme.colors.warning
        // Chances of rain and snow
        property color rainColor: theme.colors.accent
        property color errorColor: theme.colors.critical
        property color textColor: theme.colors.accent
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The mark of the temperature now on today's bar
        property color markerColor: theme.popup.background
        property color popupColor: theme.popup.background
        property color currentWeatherColor: (theme as Themes.FelidbarTheme)?.weatherAccent ?? theme.colors.accent
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        readonly property PopupIcons popupIcons: PopupIcons {
            refresh: "\ue5d5"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int menuWidth: 200
        property color menuColor: theme.menu.background
        property color menuTextColor: theme.colors.text
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
        property color popupCardColor: Qt.tint(popupColor, Qt.alpha(theme.colors.accent, 0.10))
        property color popupTonalColor: Qt.tint(popupColor, Qt.alpha(theme.colors.accent, 0.20))
        property color accentColor: theme.colors.accent
        property color textOnAccentColor: theme.colors.textOnAccent
        property color moistureColor: theme.colors.success
        property color heatColor: theme.colors.critical
        property color popupDividerColor: theme.colors.divider
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property font forecastFont
        forecastFont.family: theme.popup.font.family
        forecastFont.pixelSize: 14
        property font readingFont
        readingFont.family: theme.popup.font.family
        readingFont.pixelSize: 20
        readingFont.weight: Font.DemiBold
        property font hourFont
        hourFont.family: theme.popup.font.family
        hourFont.pixelSize: 12
        property font nowFont
        nowFont.family: theme.popup.font.family
        nowFont.pixelSize: 12
        nowFont.weight: 600
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: weather.theme
    }

    property bool showAlternate: false

    // YASB's own picture for each condition, where settings.pictures has none
    readonly property var builtinPictures: ({
        sunnyDay: Qt.resolvedUrl("icons/sunny-day.svg"),
        clearNight: Qt.resolvedUrl("icons/clear-night.svg"),
        cloudyDay: Qt.resolvedUrl("icons/cloudy-day.svg"),
        cloudyNight: Qt.resolvedUrl("icons/cloudy-night.svg"),
        foggyDay: Qt.resolvedUrl("icons/foggy.svg"),
        foggyNight: Qt.resolvedUrl("icons/foggy.svg"),
        drizzleDay: Qt.resolvedUrl("icons/drizzle.svg"),
        drizzleNight: Qt.resolvedUrl("icons/drizzle.svg"),
        rainyDay: Qt.resolvedUrl("icons/rainy-day.svg"),
        rainyNight: Qt.resolvedUrl("icons/rainy-night.svg"),
        snowyDay: Qt.resolvedUrl("icons/snowy.svg"),
        snowyNight: Qt.resolvedUrl("icons/snowy.svg"),
        thunderstormDay: Qt.resolvedUrl("icons/thunderstorm.svg"),
        thunderstormNight: Qt.resolvedUrl("icons/thunderstorm.svg"),
        default: Qt.resolvedUrl("icons/sunny-day.svg")
    })

    readonly property var values: forecast.values
    readonly property var allHours: selected && panel.visible ? [].concat(...forecast.hours) : []
    readonly property int currentHourIndex: {
        const hourKey = (forecast.current.time ?? "").slice(0, 13)
        return allHours.findIndex(hour => hour.time.slice(0, 13) === hourKey)
    }
    readonly property var upcomingHours: currentHourIndex >= 0
        ? allHours.slice(currentHourIndex, currentHourIndex + 48) : forecast.upcoming
    readonly property var currentHour: upcomingHours[0] ?? ({})
    readonly property string glyph: settings.glyphs[forecast.condition] ?? settings.glyphs["default"] ?? ""
    readonly property string text: forecast.hasLocation ? format(showAlternate ? settings.alternateLabel : settings.label) : settings.noLocationLabel
    // When the forecast was fetched: the time today, the day and time before
    readonly property string updated: {
        const at = forecast.updated
        if (!(at instanceof Date) || isNaN(at))
            return ""
        const time = Qt.formatTime(at, settings.timeFormat === "12h" ? "h:mm AP" : "HH:mm")
        return at.toDateString() === new Date().toDateString() ? time
            : `${ColorSchemes.locale.dayName(at.getDay(), Locale.ShortFormat)} ${time}`
    }

    function format(template: string): string {
        return template.replace(/\{(\w+)\}/g, (match, key) => weather.values[key] ?? match)
    }

    readonly property string currentDescription: conditionDescription(forecast.current) || values.condition_text || ""

    function conditionDescription(data: var): string {
        const key = ({
            0: data?.isDay || data?.condition === "sunnyDay" ? "sunny" : "clear",
            1: "mostlyClear", 2: "partlyCloudy", 3: "overcast", 45: "fog", 48: "rimeFog",
            51: "lightDrizzle", 53: "drizzle", 55: "heavyDrizzle", 56: "freezingDrizzle", 57: "freezingDrizzle",
            61: "lightRain", 63: "rain", 65: "heavyRain", 66: "freezingRain", 67: "freezingRain",
            71: "lightSnow", 73: "snow", 75: "heavySnow", 77: "snowGrains",
            80: "rainShowers", 81: "rainShowers", 82: "heavyRainShowers", 85: "snowShowers", 86: "snowShowers",
            95: "thunderstorm", 96: "thunderstormWithHail", 99: "thunderstormWithHail"
        })[data?.weatherCode]
        return key ? ColorSchemes.translate("weather." + key) : data?.text ?? ""
    }

    // A chance of rain or snow, empty when Open-Meteo has none
    function chance(value: var): string {
        return Number.isFinite(value) ? `${Math.round(value)}%` : ""
    }

    // A temperature in whole degrees, for the hours and days: 12°
    function whole(value: var): string {
        return Number.isFinite(value) ? `${Math.round(value)}°` : "--"
    }

    function measure(value: var, unit: string, decimals: int): string {
        if (!Number.isFinite(value))
            return "—"
        const rounded = Number(value.toFixed(decimals))
        const number = rounded.toLocaleString(ColorSchemes.locale, "f", Number.isInteger(rounded) ? 0 : decimals)
        return unit === "%" ? number + "%" : unit === "" ? number : `${number} ${unit}`
    }

    function direction(value: var): string {
        const keys = [
            "weather.compassN", "weather.compassNNE", "weather.compassNE", "weather.compassENE",
            "weather.compassE", "weather.compassESE", "weather.compassSE", "weather.compassSSE",
            "weather.compassS", "weather.compassSSW", "weather.compassSW", "weather.compassWSW",
            "weather.compassW", "weather.compassWNW", "weather.compassNW", "weather.compassNNW"
        ]
        return Number.isFinite(value) ? ColorSchemes.translate(keys[(Math.round(value / 22.5) + 16) % 16]) : ""
    }

    function uvLevel(value: var): string {
        if (!Number.isFinite(value))
            return ""
        return value < 3 ? ColorSchemes.translate("weather.low") : value < 6 ? ColorSchemes.translate("weather.uvModerate") : value < 8 ? ColorSchemes.translate("weather.high")
            : value < 11 ? ColorSchemes.translate("weather.veryHigh") : ColorSchemes.translate("weather.extreme")
    }

    function duration(seconds: var): string {
        if (!Number.isFinite(seconds))
            return "—"
        const minutes = Math.round(seconds / 60)
        return ColorSchemes.translate("format.hoursMinutes").arg(Math.floor(minutes / 60)).arg(minutes % 60)
    }

    function pressureTrend(): string {
        const now = currentHour.pressure
        const previous = allHours[currentHourIndex - 3]?.pressure
        if (!Number.isFinite(now) || !Number.isFinite(previous))
            return ColorSchemes.translate("weather.atSeaLevel")
        const delta = now - previous
        if (Math.abs(delta) < 0.5)
            return ColorSchemes.translate("weather.steadyOverTheLast3H")
        return ColorSchemes.translate("weather.in3H").arg(delta > 0 ? "+" : "−")
            .arg(measure(Math.abs(delta), forecast.unitLabels.pressure ?? "hPa", 1))
    }

    function visibilityDistance(): string {
        const distance = currentHour.visibility
        const feet = forecast.unitLabels.visibility === "ft"
        return measure(Number.isFinite(distance) ? distance / (feet ? 5280 : 1000) : null, feet ? "mi" : "km", 1)
    }

    function picture(condition: string): url {
        return settings.pictures[condition] ?? builtinPictures[condition] ?? settings.pictures["default"]
            ?? builtinPictures["default"]
    }

    function dayName(index: int, weekday: int, format: int): string {
        return index === 0 ? ColorSchemes.translate("common.today") : ColorSchemes.locale.dayName(weekday, format)
    }

    // A colour from coldColor at 0 to warmColor at 1, through the hues between them
    function warmth(position: real): color {
        return Qt.tint(settings.coldColor, Qt.alpha(settings.warmColor, position))
    }

    required property BackdropPopup panel
    required property Item anchorItem
    required property bool selected
    readonly property bool tipVisible: weatherTip.visible
    signal requested()
    signal backRequested()

    readonly property Component summary: DayBanner {
        settings: weather.settings
        forecast: weather.forecastService
        description: weather.currentDescription
        onClicked: weather.requested()
    }
    readonly property alias forecastService: forecast

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: !forecast.hasLocation ? ColorSchemes.translate("weather.weatherNoLocationSet")
        : forecast.ready ? ColorSchemes.translate("weather.conditionsLabel").arg(values.location).arg(values.temp).arg(currentDescription)
        : ColorSchemes.translate("weather.locationLabel").arg(values.location)
    Accessible.expanded: panel.visible && selected
    Accessible.onPressAction: requested()
    Keys.onReturnPressed: requested()
    Keys.onEnterPressed: requested()
    Keys.onSpacePressed: requested()

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        visible: weather.activeFocus && weather.Window.active
        color: "transparent"
        border.color: weather.theme.colors.text
        radius: 8
    }

    WeatherForecast {
        id: forecast

        locationId: weather.settings.locationId
        units: weather.settings.units
        forecastDays: weather.settings.forecastDays
        updateInterval: weather.settings.updateInterval
        hideDecimal: weather.settings.hideDecimal
        timeFormat: weather.settings.timeFormat
    }

    Hotkey {
        keys: weather.settings.hotkey
        onActivated: weather.requested()
    }

    component FieldMenuItem: FieldMenu.Entry {
        id: action

        implicitHeight: 34
        leftPadding: 12
        rightPadding: 12
        contentItem: PopupText {
            text: action.text
            muted: !action.enabled
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 10
            color: action.highlighted ? weather.settings.popupTonalColor : "transparent"
        }
    }

    component Glyph: Text {
        textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.family: weather.settings.iconFont.family
        font.weight: weather.settings.iconFont.weight
        font.variableAxes: weather.settings.iconFont.variableAxes
    }

    component Picture: Image {
        property string condition

        source: weather.picture(condition)
        sourceSize: Qt.size(width, height)
        fillMode: Image.PreserveAspectFit
    }

    component ConditionIcon: Item {
        id: conditionIcon

        required property string condition
        readonly property string symbol: weather.settings.glyphs[condition] ?? weather.settings.glyphs["default"] ?? ""
        readonly property bool usePicture: Boolean(weather.settings.pictures[condition]) || symbol === ""

        Picture {
            anchors.fill: parent
            condition: conditionIcon.condition
            visible: conditionIcon.usePicture
            source: conditionIcon.usePicture ? weather.picture(condition) : ""
        }
        Glyph {
            anchors.fill: parent
            visible: !conditionIcon.usePicture
            text: conditionIcon.symbol
            font.pixelSize: Math.max(1, Math.min(width, height))
            color: conditionIcon.condition === "sunnyDay" ? weather.settings.warmColor : weather.settings.currentWeatherColor
        }
    }

    // A chance of rain or snow behind a drop
    component Chance: Row {
        id: chanceRow

        property var value

        spacing: 2
        visible: Number.isFinite(value)

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            width: 9
            height: 9
            text: "\ue798"
            font.pixelSize: 9
            color: weather.settings.rainColor
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: weather.chance(chanceRow.value)
            color: weather.settings.rainColor
            font: weather.settings.popupSmallFont
        }
    }

    // Text in the popup: plain, in its ink or muted colour, cut short with an ellipsis
    component PopupText: Text {
        property bool muted: false

        textFormat: Text.PlainText
        elide: Text.ElideRight
        color: muted ? weather.settings.popupTertiaryTextColor : weather.settings.popupTextColor
        font: weather.settings.popupFont
    }

    component Card: Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: weather.settings.panelInset
        Layout.rightMargin: weather.settings.panelInset
        radius: 20
        color: weather.settings.popupCardColor
    }

    component ActionButton: WeatherActionButton {
        settings: weather.settings
    }

    component SectionTitle: PopupText {
        Layout.fillWidth: true
        Layout.leftMargin: weather.settings.panelInset + 2
        Layout.rightMargin: weather.settings.panelInset
        Layout.topMargin: 3
        font.family: weather.settings.forecastFont.family
        font.pixelSize: weather.settings.forecastFont.pixelSize
        color: weather.settings.popupTextColor
        font.weight: Font.DemiBold
    }

    component Chip: Rectangle {
        property alias text: chipText.text
        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 30
        radius: height / 2
        color: weather.settings.popupTonalColor
        PopupText {
            id: chipText
            anchors.centerIn: parent
            font: weather.settings.popupSmallFont
        }
    }

    component MetricTile: Rectangle {
        id: tile
        required property var metric
        property string symbol: metric[4] ?? ""
        readonly property color tone: metric[3] ?? weather.settings.accentColor
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: readings.implicitHeight + 16
        radius: 16
        color: Qt.tint(weather.settings.popupColor, Qt.alpha(tone, 0.15))
        Accessible.role: Accessible.StaticText
        Accessible.name: metric.slice(0, 3).filter(part => part).join(", ")

        ColumnLayout {
            id: readings
            anchors.fill: parent
            anchors.margins: 8
            anchors.leftMargin: tile.symbol ? 31 : 10
            anchors.rightMargin: 8
            spacing: 1

            PopupText {
                Layout.fillWidth: true
                text: tile.metric[0]
                color: weather.settings.popupSecondaryTextColor
                font: weather.settings.popupSmallFont
            }
            PopupText {
                Layout.fillWidth: true
                text: tile.metric[1]
                color: weather.settings.popupTextColor
                font: weather.settings.readingFont
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 16
            }
            PopupText {
                Layout.fillWidth: true
                text: tile.metric[2]
                wrapMode: Text.Wrap
                color: weather.settings.popupSecondaryTextColor
                font: weather.settings.popupSmallFont
            }
        }

        Text {
            x: 8
            y: 11
            visible: tile.symbol !== ""
            text: tile.symbol
            font.family: weather.settings.popupIconFont.family
            font.pixelSize: 18
            color: tile.tone
            Accessible.ignored: true
        }
    }

    Row {
        id: row

        height: parent.height
        spacing: 6

        Picture {
            objectName: "picture"
            y: Math.round((parent.height - height) / 2)
            width: weather.settings.iconSize
            height: weather.settings.iconSize
            visible: weather.settings.showIcon && weather.glyph === ""
            condition: forecast.condition
            opacity: (forecast.ready ? 1 : 0.55) * (area.containsMouse ? 0.78 : 1)

            Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        }

        Glyph {
            objectName: "glyph"
            y: Math.round((parent.height - height) / 2)
            width: weather.settings.iconSize
            height: weather.settings.iconSize
            visible: weather.settings.showIcon && weather.glyph !== ""
            text: weather.glyph
            color: weatherHover.color
            opacity: forecast.ready ? 1 : 0.55
            font.pixelSize: Math.round(weather.settings.iconSize * 8 / 9)

            BarIconHover {
                id: weatherHover
                theme: weather.theme
                baseColor: weather.settings.textColor
                hovered: area.containsMouse
            }
        }

        Label {
            objectName: "label"
            anchors.verticalCenter: parent.verticalCenter
            visible: (!weather.settings.showIcon
                || (weather.bar.widgetText.Weather && !weather.bar.iconsOnlyWeather)) && text !== ""
            text: weather.text
            textFormat: Text.PlainText
            color: weatherHover.color
            font: weather.settings.font
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        anchors.rightMargin: -9
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                weather.requested()
            else
                weather.showAlternate = !weather.showAlternate
        }
    }

    BarInfoToolTip {
        id: weatherTip

        property double openedAt: Date.now()
        readonly property bool ready: forecast.hasLocation && forecast.ready
        readonly property bool cached: ready && (forecast.error !== ""
            || openedAt - forecast.updated?.getTime() > 2 * forecast.updateInterval)
        readonly property bool showStatus: forecast.hasLocation && (!ready || cached)
        cornerRadius: (weather.theme as Themes.FelidbarTheme)?.popupCornerRadius
            ?? weather.theme.popup.radius

        objectName: "weatherPreview"
        bar: weather.bar
        anchorItem: weather.anchorItem
        hoverRequested: weather.settings.tooltip && area.containsMouse && !area.pressed && !weather.panel.visible
        horizontalPadding: 10
        verticalPadding: 10
        surfaceColor: weather.settings.popupColor
        width: Math.min(264, weather.Screen.width - 16)
        font: weather.settings.popupFont
        text: !forecast.hasLocation ? ColorSchemes.translate("weather.chooseAForecastLocation")
            : weather.values.location || forecast.location.name
        onAboutToShow: openedAt = Date.now()

        contentItem: ColumnLayout {
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: weatherTip.text
                textFormat: Text.PlainText
                wrapMode: forecast.hasLocation ? Text.NoWrap : Text.Wrap
                elide: forecast.hasLocation ? Text.ElideRight : Text.ElideNone
                color: weather.settings.popupSecondaryTextColor
            }

            BarInfoBadge {
                theme: weather.theme
                visible: weatherTip.showStatus
                glyph: weatherTip.cached ? "\ue8b5" : forecast.error ? "\ue002" : "\ue5d5"
                tone: weatherTip.cached ? weather.theme.colors.warning
                    : forecast.error ? weather.theme.colors.critical : weather.settings.currentWeatherColor
                text: weatherTip.cached ? (weather.updated
                    ? ColorSchemes.translate("weather.savedForecastAt").arg(weather.updated)
                    : ColorSchemes.translate("weather.savedForecast"))
                    : ColorSchemes.translate(forecast.error ? "weather.forecastUnavailable" : "weather.loadingForecast")
            }

            Label {
                Layout.fillWidth: true
                visible: forecast.hasLocation && !weatherTip.ready && forecast.error !== ""
                text: forecast.error
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: 11
                color: weather.settings.popupSecondaryTextColor
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: currentConditions.implicitHeight + 16
                visible: weatherTip.ready
                radius: Math.min(16, weatherTip.cornerRadius)
                color: Qt.tint(weather.theme.colors.backgroundSecondary, Qt.alpha(weather.settings.currentWeatherColor, 0.20))

                RowLayout {
                    id: currentConditions

                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Label {
                                text: weather.values.temp ?? ""
                                textFormat: Text.PlainText
                                font.pixelSize: 26
                                font.weight: Font.DemiBold
                                color: weather.settings.popupTextColor
                            }

                            Chip {
                                Layout.preferredHeight: 20
                                text: ColorSchemes.translate("weather.feelsLikeTemperature").arg(weather.values.feelslike ?? "—")
                                color: Qt.alpha(weather.settings.popupTextColor, 0.13)
                            }
                        }

                        Label {
                            Layout.fillWidth: true
                            text: weather.currentDescription
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: weather.settings.popupSecondaryTextColor
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: Math.min(width / 2, weatherTip.cornerRadius)
                        color: Qt.alpha(weather.settings.currentWeatherColor, 0.17)

                        ConditionIcon {
                            anchors.centerIn: parent
                            width: 26
                            height: width
                            condition: forecast.condition
                        }
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                visible: weatherTip.ready
                text: [
                    `${ColorSchemes.translate("weather.humidity")} ${weather.values.humidity ?? "—"}`,
                    `${ColorSchemes.translate("weather.wind")} ${weather.measure(forecast.current.windSpeed, forecast.unitLabels.windSpeed ?? "", 1)}`
                ].join(" · ") + "\n"
                    + ColorSchemes.translate("weather.lowHigh").arg(weather.values.min_temp ?? "—").arg(weather.values.max_temp ?? "—")
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.pixelSize: 11
                color: weather.settings.popupSecondaryTextColor
            }
        }
    }

    component HeaderButton: ActionButton {
        idleInk: weather.theme.colors.accent
        surface: ColorSchemes.headerActionFill(weather.theme, hovered || down)
        implicitWidth: 34
        implicitHeight: 34
        leftPadding: 0
        rightPadding: 0
        font.family: weather.settings.popupIconFont.family
        font.pixelSize: 18
    }

    readonly property Component page: Item {
        id: popup
        readonly property alias handle: panelHeading
        readonly property bool showing: weather.panel.visible && weather.selected
        property bool expanded: false
        implicitHeight: picking || !forecast.ready ? popupContent.implicitHeight : 552

        function reset() {
            day = 0
            choosing = false
            expanded = false
            forecastScroll.contentY = 0
            if (!forecast.hasLocation)
                Qt.callLater(focusSearch)
        }

        function focusSearch() {
            if (showing && picking)
                searchLoader.item?.input.forceActiveFocus()
        }

        function pick(place: var) {
            forecast.setLocation(place)
            reset()
        }

        function back() {
            if (choosing && forecast.hasLocation) {
                choosing = false
            } else if (expanded) {
                expanded = false
                forecastScroll.contentY = 0
            } else {
                weather.backRequested()
            }
        }

        onDayChanged: {
            hoursView.positionViewAtBeginning()
            if (detailSection.item)
                detailSection.item.resetHours()
        }
        readonly property var hours: !showing || picking || !weather.settings.showHourly ? []
            : (day === 0 ? weather.upcomingHours : forecast.hours[day] ?? []).filter(hour => Number.isFinite(hour.temperature))
        // The day whose hours the graph shows
        property int day: 0
        // While a new place is being searched for
        property bool choosing: false
        readonly property bool picking: choosing || !forecast.hasLocation
        readonly property string error: picking ? forecast.searchError : forecast.error
        readonly property var today: forecast.days[0] ?? ({})
        readonly property var rainHours: detailSection.active ? weather.upcomingHours.slice(0, 12) : []
        readonly property var overviewMetrics: detailSection.active ? [
            [ColorSchemes.translate("weather.wind"), weather.measure(forecast.current.windSpeed, forecast.unitLabels.windSpeed ?? "", 1),
                [weather.direction(forecast.current.windDirection),
                ColorSchemes.translate("weather.gusts").arg(weather.measure(forecast.current.windGusts, forecast.unitLabels.windSpeed ?? "", 0))]
                .filter(part => part).join(" · "), weather.settings.currentWeatherColor, "\uefd8"],
            [ColorSchemes.translate("weather.humidity"), weather.values.humidity, ColorSchemes.translate("weather.dewPoint")
                .arg(weather.measure(weather.currentHour.dewPoint, forecast.unitLabels.temperature ?? "", 1)), weather.settings.moistureColor, "\ue798"],
            [ColorSchemes.translate("weather.precipitationToday"), weather.values.precipitation_probability,
                ColorSchemes.translate("weather.highestHourlyChance"), weather.settings.rainColor, "\uf176"],
            [ColorSchemes.translate("weather.uvToday"), weather.measure(today.uvIndex, "", 1),
                weather.uvLevel(today.uvIndex), weather.settings.warmColor, "\ue518"]
        ] : []
        readonly property var details: detailSection.active ? [
            [ColorSchemes.translate("weather.uvIndex"), weather.measure(weather.currentHour.uvIndex, "", 1),
                weather.uvLevel(weather.currentHour.uvIndex), weather.settings.warmColor, "\ue518"],
            [ColorSchemes.translate("weather.feelsLikeTitle"), weather.values.feelslike, ColorSchemes.translate("weather.actual").arg(weather.values.temp), weather.settings.heatColor, "\ue846"],
            [ColorSchemes.translate("weather.pressure"), weather.measure(forecast.current.pressure, forecast.unitLabels.pressure ?? "hPa", 1),
                weather.pressureTrend(), weather.settings.accentColor, "\ue9e4"],
            [ColorSchemes.translate("weather.visibility"), weather.visibilityDistance(),
                ColorSchemes.translate("weather.thisHour"), weather.settings.accentColor, "\ue8f4"],
            [ColorSchemes.translate("weather.next24Hours"), weather.measure(ForecastMath.nextDayPrecipitation(weather.upcomingHours), forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.expectedPrecipitation"), weather.settings.accentColor, "\uf176"],
            [ColorSchemes.translate("weather.cloudiness"), weather.values.cloud, ColorSchemes.translate("weather.cloudCover"), weather.settings.accentColor, "\ue2bd"],
            [ColorSchemes.translate("weather.todaysTotal"), weather.measure(today.precipitation, forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.expectedPrecipitation")],
            [ColorSchemes.translate("weather.daylight"), weather.duration(today.daylight), ColorSchemes.translate("weather.fromSunriseToSunset"), weather.settings.warmColor],
            [ColorSchemes.translate("weather.wetBulbTemperature"), weather.measure(ForecastMath.wetBulb(forecast.current.temperature,
                forecast.current.humidity, weather.settings.units === "imperial"), forecast.unitLabels.temperature ?? "", 1),
                ColorSchemes.translate("weather.estimate"), weather.settings.moistureColor],
            [ColorSchemes.translate("weather.currentPrecipitation"), weather.measure(forecast.current.precipitation, forecast.unitLabels.precipitation ?? "", 1),
                ColorSchemes.translate("weather.latestReading")]
        ] : []

        ColumnLayout {
            id: popupContent
            anchors.fill: parent
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 12
                Layout.preferredHeight: 42
                spacing: 6
                HeaderButton {
                    objectName: "back"
                    text: "\ue5c4"
                    Accessible.name: ColorSchemes.translate("day.back")
                    onClicked: popup.back()
                }
                Column {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 1
                    PopupText {
                        id: panelHeading
                        width: parent.width
                        text: popup.picking ? ColorSchemes.translate("weather.chooseALocation")
                            : forecast.location.name ?? ""
                        font.pixelSize: 17
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    PopupText {
                        width: parent.width
                        visible: !popup.picking && text !== ""
                        text: forecast.location.region ?? ""
                        muted: true
                        font: weather.settings.popupSmallFont
                        elide: Text.ElideRight
                    }
                }
                HeaderButton {
                    objectName: "changeLocation"
                    visible: !popup.picking
                    text: "\uef7a"
                    Accessible.name: ColorSchemes.translate("weather.changeLocation")
                    onClicked: {
                        popup.choosing = true
                        Qt.callLater(popup.focusSearch)
                    }
                }
                HeaderButton {
                    objectName: "refresh"
                    visible: !popup.picking
                    enabled: !forecast.loading
                    text: weather.settings.popupIcons.refresh
                    Accessible.name: ColorSchemes.translate("weather.refresh")
                    onClicked: forecast.refresh()
                }
                PopupPinButton { panelWindow: weather.panel }
            }
            // The header's bottom line, which the loading bar runs along
            LoadingLine {
                Layout.fillWidth: true
                visible: running
                running: popup.showing && (popup.picking ? forecast.searching : forecast.loading)
                trackColor: weather.settings.popupDividerColor
            }

            PopupText {
                objectName: "error"
                Layout.fillWidth: true
                Layout.leftMargin: weather.settings.panelInset
                Layout.rightMargin: weather.settings.panelInset
                Layout.topMargin: 6
                visible: popup.error !== ""
                text: popup.error
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                color: weather.settings.errorColor
                font: weather.settings.popupSmallFont
            }

            PopupText {
                objectName: "placeholder"
                Layout.fillWidth: true
                Layout.topMargin: 24
                Layout.bottomMargin: 24
                visible: !popup.picking && !forecast.ready
                    text: forecast.loading ? ColorSchemes.translate("weather.loadingForecast") : ColorSchemes.translate("weather.forecastUnavailable")
                horizontalAlignment: Text.AlignHCenter
                muted: true
            }

            Flickable {
                id: forecastScroll
                objectName: "forecast"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                visible: !popup.picking && forecast.ready
                clip: true
                contentWidth: width
                contentHeight: forecastColumn.implicitHeight
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ThemedScrollBar { ink: weather.settings.popupSecondaryTextColor }

                ColumnLayout {
                    id: forecastColumn
                    width: forecastScroll.width
                    spacing: 10

                    DayBanner {
                        Layout.fillWidth: true
                        Layout.leftMargin: 12
                        Layout.rightMargin: 12
                        visible: !popup.expanded
                        settings: weather.settings
                        forecast: weather.forecastService
                        description: weather.currentDescription
                        overview: false
                    }
                    Card {
                        implicitHeight: 82
                        visible: !popup.expanded && popup.hours.length > 0
                        ListView {
                            id: hoursView
                            anchors.fill: parent
                            anchors.margins: 4
                            clip: true
                            orientation: ListView.Horizontal
                            boundsBehavior: Flickable.StopAtBounds
                            model: popup.hours
                            delegate: Item {
                                id: hourCell
                                required property var modelData
                                width: hoursView.width / 6
                                height: hoursView.height
                                Rectangle {
                                    anchors.fill: parent
                                    radius: 12
                                    visible: parent.modelData.now === true
                                    color: weather.settings.popupTonalColor
                                }
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 3
                                    PopupText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: hourCell.modelData.now ? ColorSchemes.translate("common.now") : hourCell.modelData.timeText
                                        font: weather.settings.hourFont
                                    }
                                    ConditionIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: 21; height: 21
                                        condition: hourCell.modelData.condition
                                    }
                                    PopupText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: weather.whole(hourCell.modelData.temperature)
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                            WheelHandler {
                                onWheel: event => hoursView.contentX = Math.max(0, Math.min(hoursView.contentWidth - hoursView.width,
                                    hoursView.contentX - Math.sign(event.angleDelta.y) * hoursView.width / 6))
                            }
                        }
                    }
                    SectionTitle {
                        visible: !popup.expanded
                        text: ColorSchemes.translate("weather.nextDays").arg(forecast.days.length)
                    }

                    Card {
                        id: dayList
                        visible: !popup.expanded

                        readonly property bool compact: width < 300
                        // The coldest and warmest of the days, which every bar is measured against
                        readonly property real low: Math.min(...forecast.days.map(day => day.low).filter(Number.isFinite))
                        readonly property real high: Math.max(...forecast.days.map(day => day.high).filter(Number.isFinite))

                        function position(value: real): real {
                            return high > low ? Math.max(0, Math.min((value - low) / (high - low), 1)) : 0.5
                        }

                        implicitHeight: dayColumn.implicitHeight + 12

                        Column {
                            id: dayColumn

                            x: 6
                            y: 6
                            width: parent.width - 12

                            Repeater {
                                objectName: "days"
                                model: popup.showing && !popup.expanded && !popup.picking ? forecast.days : []

                                delegate: Item {
                                    id: dayRow

                                    required property var modelData
                                    required property int index
                                    // A later day whose hours show; today's show without it being picked
                                    readonly property bool selected: weather.settings.showHourly && popup.day === index

                                     width: dayColumn.width
                                     height: 27
                                     activeFocusOnTab: weather.settings.showHourly
                                    Accessible.role: Accessible.Button
                                    Accessible.name: `${weather.dayName(index, modelData.weekday, Locale.LongFormat)}, `
                                        + ColorSchemes.translate("weather.highLow").arg(modelData.highText).arg(modelData.lowText)
                                     Accessible.onPressAction: popup.day = index
                                     Keys.onReturnPressed: popup.day = index
                                     Keys.onSpacePressed: popup.day = index
                                    InternalToolTip {
                                        theme: weather.theme
                                        requested: dayArea.containsMouse
                                        delay: 500
                                        text: weather.conditionDescription(dayRow.modelData)
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                         radius: 12
                                         border.width: dayRow.activeFocus ? 1 : 0
                                         border.color: weather.settings.accentColor
                                        color: dayRow.selected ? weather.settings.popupTonalColor
                                            : dayArea.containsMouse && weather.settings.showHourly ? weather.settings.popupHoverColor : "transparent"
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: dayList.compact ? 8 : 12
                                        anchors.rightMargin: anchors.leftMargin
                                        spacing: dayList.compact ? 5 : 7

                                        PopupText {
                                            Layout.preferredWidth: dayList.compact ? 40 : 52
                                            text: weather.dayName(dayRow.index, dayRow.modelData.weekday, Locale.ShortFormat)
                                            font: weather.settings.forecastFont
                                        }

                                        ConditionIcon {
                                            Layout.preferredWidth: 20
                                            Layout.preferredHeight: 20
                                            condition: dayRow.modelData.condition
                                        }

                                        Item {
                                            Layout.preferredWidth: 44
                                            Layout.fillHeight: true

                                            Chance {
                                                anchors.verticalCenter: parent.verticalCenter
                                                value: dayRow.modelData.precipitationChance
                                            }
                                        }

                                        PopupText {
                                            Layout.preferredWidth: 34
                                            horizontalAlignment: Text.AlignRight
                                            text: weather.whole(dayRow.modelData.low)
                                            color: weather.settings.popupSecondaryTextColor
                                            font: weather.settings.forecastFont
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: dayList.compact ? 24 : 0
                                            Layout.preferredHeight: 4

                                            Rectangle {
                                                anchors.fill: parent
                                                radius: 2
                                                color: Qt.alpha(weather.settings.popupTextColor, 0.1)
                                            }

                                            Rectangle {
                                                id: span

                                                readonly property real from: dayList.position(dayRow.modelData.low)
                                                readonly property real to: dayList.position(dayRow.modelData.high)

                                                x: from * parent.width
                                                width: Math.max(height, (to - from) * parent.width)
                                                height: parent.height
                                                radius: 2
                                                visible: Number.isFinite(dayRow.modelData.low) && Number.isFinite(dayRow.modelData.high)
                                                // The day's stretch of the week's cold to warm
                                                gradient: Gradient {
                                                    orientation: Gradient.Horizontal

                                                    GradientStop { position: 0; color: weather.warmth(span.from) }
                                                    GradientStop { position: 1; color: weather.warmth(span.to) }
                                                }
                                            }

                                            // The temperature now, on today's bar
                                            Rectangle {
                                                x: dayList.position(forecast.current.temperature) * parent.width - width / 2
                                                y: (parent.height - height) / 2
                                                width: 8
                                                height: 8
                                                radius: 4
                                                visible: dayRow.index === 0 && Number.isFinite(forecast.current.temperature)
                                                color: weather.settings.markerColor
                                                border.width: 2
                                                border.color: weather.settings.popupTextColor
                                            }
                                        }

                                        PopupText {
                                            Layout.preferredWidth: 34
                                            horizontalAlignment: Text.AlignRight
                                            text: weather.whole(dayRow.modelData.high)
                                            font: weather.settings.forecastFont
                                        }
                                    }

                                    MouseArea {
                                        id: dayArea

                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: weather.settings.showHourly ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (weather.settings.showHourly)
                                                popup.day = dayRow.index
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Loader {
                        id: detailSection
                        Layout.fillWidth: true
                        visible: active
                        active: popup.showing && popup.expanded && forecast.ready && !popup.picking
                        sourceComponent: ColumnLayout {
                            spacing: 10
                            function resetHours() { hourly.resetScroll() }
                            PopupText {
                                Layout.fillWidth: true
                                Layout.leftMargin: weather.settings.panelInset
                                Layout.rightMargin: weather.settings.panelInset
                                readonly property string description: weather.conditionDescription(popup.today)
                                visible: description !== ""
                                text: ColorSchemes.translate("weather.todayCondition").arg(description)
                                wrapMode: Text.Wrap
                            }
                            SectionTitle {
                                visible: hourly.visible
                                text: popup.day === 0 ? ColorSchemes.translate("weather.nextHoursCount").arg(hourly.hours.length)
                                    : ColorSchemes.translate("weather.hourly").arg(weather.dayName(popup.day, forecast.days[popup.day]?.weekday ?? 0, Locale.LongFormat))
                            }

                            HourlyForecast {
                                id: hourly
                                settings: weather.settings
                                hours: popup.hours

                                hourDelegate: Item {
                                    id: hour

                                    required property var modelData
                                    required property int index
                                    readonly property real lineY: hourly.points[index]?.y ?? hourly.graphBottom
                                    readonly property string dateKey: modelData.time.slice(0, 10)
                                    readonly property bool dayStart: index === 0
                                        || hourly.hours[index - 1].time.slice(0, 10) !== dateKey

                                    x: index * hourly.hourWidth
                                    width: hourly.hourWidth
                                    height: hourly.plotHeight
                                    Accessible.role: Accessible.StaticText
                                    Accessible.name: [modelData.now ? ColorSchemes.translate("common.now") : modelData.timeText, weather.conditionDescription(modelData),
                                        modelData.temperatureText, hourly.chances
                                            ? (weather.chance(hourly.values[index]) || ColorSchemes.translate("weather.noHourlyData"))
                                            : weather.chance(modelData.precipitationChance)]
                                        .filter(part => part).join(", ")

                                    Rectangle {
                                        visible: hour.dayStart && hour.index > 0
                                        width: 1
                                        height: parent.height - 12
                                        y: 5
                                        color: weather.settings.popupDividerColor
                                    }
                                    PopupText {
                                        visible: hour.dayStart || hour.index === hourly.firstVisibleHour
                                        width: parent.width
                                        y: 3
                                        horizontalAlignment: Text.AlignHCenter
                                        text: ColorSchemes.locale.toString(new Date(hour.dateKey + "T12:00:00"), "dd MMM")
                                        font: weather.settings.hourFont
                                    }

                                    PopupText {
                                        width: parent.width
                                        y: hour.lineY - height - 3
                                        horizontalAlignment: Text.AlignHCenter
                                        text: hourly.chances ? (weather.chance(hourly.values[hour.index]) || "—")
                                            : weather.whole(hour.modelData.temperature)
                                        font: weather.settings.forecastFont
                                    }

                                    ConditionIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 81
                                        width: 24
                                        height: 24
                                        condition: hour.modelData.condition
                                    }

                                    // The chance of rain or snow under the temperatures, the temperature under the chances
                                    Item {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: 107
                                        width: hourly.chances ? hourTemperature.implicitWidth : hourChance.width
                                        height: 14

                                        Chance {
                                            id: hourChance

                                            anchors.centerIn: parent
                                            visible: !hourly.chances && Number.isFinite(value)
                                            value: hour.modelData.precipitationChance
                                        }

                                        PopupText {
                                            id: hourTemperature

                                            anchors.centerIn: parent
                                            visible: hourly.chances
                                            text: weather.whole(hour.modelData.temperature)
                                            muted: true
                                            font: weather.settings.popupSmallFont
                                        }
                                    }

                                    PopupText {
                                        width: parent.width
                                        y: 123
                                        horizontalAlignment: Text.AlignHCenter
                                        text: hour.modelData.now ? ColorSchemes.translate("common.now") : hour.modelData.timeText
                                        muted: !hour.modelData.now
                                        font: hour.modelData.now ? weather.settings.nowFont : weather.settings.hourFont
                                    }
                                }
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: weather.settings.panelInset
                                Layout.rightMargin: weather.settings.panelInset
                                columns: 2
                                columnSpacing: 8
                                rowSpacing: 8
                                uniformCellWidths: true
                                Repeater {
                                    model: popup.overviewMetrics
                                    delegate: MetricTile {
                                        required property var modelData
                                        metric: modelData
                                    }
                                }
                            }

                            Card {
                                visible: popup.rainHours.some(hour => Number.isFinite(hour.precipitationChance))
                                implicitHeight: rainColumn.implicitHeight + 28

                                ColumnLayout {
                                    id: rainColumn
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 7

                                    PopupText {
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate("weather.chanceOfPrecipitation")
                                        color: weather.settings.accentColor
                                        font: weather.settings.forecastFont
                                    }

                                    PopupText {
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate("weather.hourlyForecastNextH").arg(popup.rainHours.length)
                                        color: weather.settings.popupSecondaryTextColor
                                        font: weather.settings.popupSmallFont
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        uniformCellSizes: true
                                        spacing: 4

                                        Repeater {
                                            model: popup.showing ? popup.rainHours : []
                                            delegate: Rectangle {
                                                id: barTrack
                                                required property var modelData
                                                readonly property bool available: Number.isFinite(modelData.precipitationChance)
                                                Layout.fillWidth: true
                                                implicitHeight: 46
                                                radius: 6
                                                color: weather.settings.popupTonalColor
                                                Accessible.role: Accessible.StaticText
                                                Accessible.name: `${modelData.timeText}: ${weather.chance(modelData.precipitationChance) || "—"}`

                                                Rectangle {
                                                    anchors.bottom: parent.bottom
                                                    width: parent.width
                                                    height: barTrack.available
                                                        ? parent.height * Math.max(0, Math.min(100, barTrack.modelData.precipitationChance)) / 100 : 0
                                                    radius: Math.min(height / 2, 6)
                                                    color: weather.settings.rainColor
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        PopupText {
                                            Layout.fillWidth: true
                                            text: popup.rainHours[0]?.now ? ColorSchemes.translate("common.now") : popup.rainHours[0]?.timeText ?? ""
                                            muted: true
                                        }
                                        PopupText {
                                            text: popup.rainHours[popup.rainHours.length - 1]?.timeText ?? ""
                                            muted: true
                                        }
                                    }
                                }
                            }

                            SectionTitle { text: ColorSchemes.translate("weather.weatherDetails") }

                            GridLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: weather.settings.panelInset
                                Layout.rightMargin: weather.settings.panelInset
                                columns: 2
                                columnSpacing: 8
                                rowSpacing: 8
                                uniformCellWidths: true
                                Repeater {
                                    model: popup.details
                                    delegate: MetricTile {
                                        required property var modelData
                                        metric: modelData
                                    }
                                }
                                    }

                            Card {
                                implicitHeight: sunColumn.implicitHeight + 28
                                color: Qt.tint(weather.settings.popupColor, Qt.alpha(weather.settings.warmColor, 0.12))
                                ColumnLayout {
                                    id: sunColumn
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 8
                                    PopupText {
                                        text: ColorSchemes.translate("weather.sun")
                                        color: weather.settings.warmColor
                                        font: weather.settings.forecastFont
                                    }
                                    Item {
                                        id: solarArc

                                        readonly property real progress: ForecastMath.solarProgress(forecast.current.time,
                                            popup.today.sunrise, popup.today.sunset)
                                        visible: Number.isFinite(popup.today.daylight) && popup.today.daylight > 0
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 54

                                        Shape {
                                            anchors.fill: parent
                                            preferredRendererType: Shape.CurveRenderer
                                            ShapePath {
                                                strokeColor: weather.settings.warmColor
                                                strokeWidth: 2
                                                capStyle: ShapePath.RoundCap
                                                fillColor: "transparent"
                                                startX: 6
                                                startY: 47
                                                PathQuad {
                                                    controlX: solarArc.width / 2
                                                    controlY: -27
                                                    x: solarArc.width - 6
                                                    y: 47
                                                }
                                            }
                                        }

                                        Rectangle {
                                            visible: solarArc.progress >= 0
                                            width: 12
                                            height: width
                                            radius: width / 2
                                            x: (solarArc.width - width) * solarArc.progress
                                            y: 41 - 148 * solarArc.progress * (1 - solarArc.progress)
                                            color: weather.settings.warmColor
                                        }
                                    }
                                     RowLayout {
                                         Layout.fillWidth: true
                                         Chip { text: ColorSchemes.translate("weather.sunrise").arg(popup.today.sunriseText ?? "—") }
                                         Chip { text: ColorSchemes.translate("weather.sunset").arg(popup.today.sunsetText ?? "—") }
                                     }
                                     PopupText {
                                         Layout.fillWidth: true
                                         wrapMode: Text.Wrap
                                         font: weather.settings.popupSmallFont
                                         muted: true
                                         text: ColorSchemes.translate("weather.solarReading")
                                     }
                                }
                            }

                            PopupText {
                                Layout.alignment: Qt.AlignHCenter
                                visible: weather.updated !== ""
                                text: ColorSchemes.translate("weather.updatedAt").arg(weather.updated)
                                muted: true
                                font: weather.settings.popupSmallFont
                            }
                        }
                    }
                }
            }
            ActionButton {
                objectName: "details"
                visible: forecast.ready && !popup.picking && !popup.expanded
                Layout.fillWidth: true
                Layout.leftMargin: 12
                Layout.rightMargin: 12
                Layout.topMargin: 6
                Layout.bottomMargin: 12
                text: ColorSchemes.translate("weather.details")
                contentItem: RowLayout {
                    spacing: 6
                    Glyph { text: "\uefd8"; font.pixelSize: 17; color: weather.settings.accentColor }
                    PopupText { text: weather.measure(forecast.current.windSpeed, forecast.unitLabels.windSpeed ?? "", 1) }
                    Glyph { text: "\ue798"; font.pixelSize: 16; color: weather.settings.moistureColor }
                    PopupText { Layout.fillWidth: true; text: weather.values.humidity ?? "—" }
                    PopupText { text: ColorSchemes.translate("weather.details"); color: weather.settings.accentColor }
                    Glyph { text: "\ue5cc"; font.pixelSize: 18; color: weather.settings.accentColor }
                }
                onClicked: {
                    popup.expanded = true
                    forecastScroll.contentY = 0
                }
            }
            Loader {
                id: searchLoader
                Layout.fillWidth: true
                active: popup.showing && popup.picking
                visible: active
                sourceComponent: LocationSearch { onPlaceChosen: place => popup.pick(place) }
            }

            component LocationSearch: ColumnLayout {
                id: searchPane
                signal placeChosen(var place)
                objectName: "search"
                readonly property alias input: field
                spacing: 0

                FieldMenu {
                    id: fieldMenu
                    settings: weather.settings
                    outlined: (weather.theme as Themes.FelidbarTheme)?.popupOutline ?? false
                    outlineColor: weather.theme.colors.cardBorder
                    padding: 6
                    spacing: 2

                    FieldMenuItem { operation: "undo" }
                    FieldMenuItem { operation: "redo" }
                    MenuSeparator {}
                    FieldMenuItem { operation: "cut" }
                    FieldMenuItem { operation: "copy" }
                    FieldMenuItem { operation: "paste" }
                    FieldMenuItem { operation: "delete" }
                    MenuSeparator {}
                    FieldMenuItem { operation: "selectAll" }
                }

                FieldMenu.Input {
                    id: field
                    editMenu: fieldMenu

                    objectName: "field"
                    Layout.fillWidth: true
                    Layout.leftMargin: weather.settings.panelInset
                    Layout.rightMargin: weather.settings.panelInset
                    Layout.topMargin: 12
                    Layout.preferredHeight: 46
                    leftPadding: 14
                    rightPadding: 14
                    placeholderText: ColorSchemes.translate("weather.searchCity")
                    // The popup follows the bar's theme, which can differ from the system's
                    color: weather.settings.popupTextColor
                    placeholderTextColor: weather.settings.popupTertiaryTextColor
                    font: weather.settings.popupFont
                    renderType: TextInput.NativeRendering
                    selectionColor: weather.settings.accentColor
                    selectedTextColor: weather.settings.textOnAccentColor
                    background: Rectangle {
                        radius: 16
                        color: weather.settings.popupCardColor
                        border.width: field.activeFocus ? 1 : 0
                        border.color: weather.settings.accentColor
                    }
                    Accessible.name: ColorSchemes.translate("weather.searchCity")
                    onTextChanged: forecast.search(text)
                    Keys.onReturnPressed: {
                        if (forecast.searchResults.length > 0)
                            searchPane.placeChosen(forecast.searchResults[0])
                    }
                }

                PopupText {
                    objectName: "hint"
                    Layout.fillWidth: true
                    Layout.margins: 16
                    visible: places.count === 0 && text !== ""
                    text: field.text.split(",")[0].trim().length < 2
                        ? ColorSchemes.translate("weather.enterACityYouCanAdd")
                        : forecast.searching ? ColorSchemes.translate("weather.searching") : forecast.searchError !== "" ? "" : ColorSchemes.translate("weather.noLocationsFound")
                    wrapMode: Text.WordWrap
                    horizontalAlignment: Text.AlignHCenter
                    muted: true
                    font: weather.settings.popupSmallFont
                }

                Flickable {
                    id: results

                    objectName: "results"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: Math.min(contentHeight, 250)
                    Layout.leftMargin: weather.settings.panelInset
                    Layout.rightMargin: weather.settings.panelInset
                    Layout.topMargin: 6
                    Layout.bottomMargin: 6
                    visible: places.count > 0
                    clip: true
                    contentHeight: resultColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ThemedScrollBar { ink: weather.settings.popupSecondaryTextColor }

                    Column {
                        id: resultColumn

                        width: results.width
                        spacing: 2

                        Repeater {
                            id: places

                            model: forecast.searchResults

                            delegate: Item {
                                id: place

                                required property var modelData

                                 width: resultColumn.width
                                 height: 44
                                 activeFocusOnTab: true
                                 Accessible.role: Accessible.Button
                                 Accessible.name: [modelData.name, modelData.region].filter(part => part).join(", ")
                                 Accessible.onPressAction: searchPane.placeChosen(modelData)
                                 Keys.onReturnPressed: searchPane.placeChosen(modelData)
                                 Keys.onSpacePressed: searchPane.placeChosen(modelData)
                                 onActiveFocusChanged: {
                                     if (activeFocus)
                                         results.contentY = Math.max(y + height - results.height, Math.min(y, results.contentY))
                                 }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 12
                                     color: place.activeFocus || placeArea.containsMouse ? weather.settings.popupHoverColor : "transparent"
                                     border.width: place.activeFocus ? 1 : 0
                                     border.color: weather.settings.accentColor
                                }

                                Column {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                     width: parent.width - 34

                                    PopupText {
                                        width: parent.width
                                        text: place.modelData.name
                                    }

                                    PopupText {
                                        width: parent.width
                                        visible: text !== ""
                                        text: place.modelData.region
                                        muted: true
                                        font: weather.settings.popupSmallFont
                                    }
                                }

                                MouseArea {
                                    id: placeArea

                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: searchPane.placeChosen(place.modelData)
                                }
                            }
                        }
                    }
                }
            }

        }
    }
}
