pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../components/Audio"
import "../../themes/ColorSchemes"

Item {
    id: media

    component PopupIcons: QtObject {
        property string cover
        property string shuffle
        property string previous
        property string play
        property string pause
        property string next
        property string repeat
        property string repeatOne
    }

    component Settings: QtObject {
        required property Theme theme

        property bool hideEmpty: true
        // The album art on the bar, in a circle; the icon glyph, in iconFont, shows while there is none
        property bool showThumbnail: true
        property int thumbnailSize: 20
        property string icon: "\ue405"
        property int iconSize: theme.bar.iconFont.pixelSize
        property bool showArtist: false
        property bool showProgressRing: false
        property bool showProgress: false
        property int maxLabelWidth: 150
        property int popupWidth: 340
        property int imageSize: 96
        property int imageRadius: 16
        property color textColor: theme.colors.text
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property color primaryGlyphColor: theme.colors.textOnAccent
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupCardColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.09))
        property color tonalColor: Qt.tint(popupCardColor, Qt.alpha(accentColor, 0.13))
        property color buttonHoverColor: Qt.tint(popupColor, Qt.alpha(popupTextColor, 0.15))
        property real popupRadius: 24
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        readonly property PopupIcons popupIcons: PopupIcons {
            cover: "\ue405"
            shuffle: "\ue043"
            previous: "\ue045"
            play: "\ue037"
            pause: "\ue034"
            next: "\ue044"
            repeat: "\ue040"
            repeatOne: "\ue041"
        }
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
        property int playIconSize: 36
        property int controlIconSize: 32
        property int coverIconSize: 40
        // The track's title and artist, and the times beside the timeline
        property font trackTitleFont
        trackTitleFont.family: theme.popup.font.family
        trackTitleFont.pixelSize: 28
        trackTitleFont.weight: Font.Bold
        readonly property font lyricFont: Qt.font({ family: popupFont.family, pixelSize: 16 })
        readonly property font currentLyricFont: Qt.font({
            family: popupFont.family, pixelSize: 18, weight: Font.DemiBold
        })
        property font artistFont
        artistFont.family: theme.popup.font.family
        artistFont.pixelSize: 15
        artistFont.weight: Font.Normal
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 12
        timeFont.weight: Font.Medium
        timeFont.features: ({ "tnum": 1 })
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.controlHover
        property color progressTrackColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.35))
        property color lyricUpcomingColor: Qt.tint(popupColor, Qt.alpha(lyricWordColor, 0.84))
        property color lyricWordColor: theme.colors.accent
        property color accentColor: theme.colors.accent
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: media.theme
        hideEmpty: true
        showThumbnail: true
        thumbnailSize: 13
        showArtist: true
        showProgressRing: true
        showProgress: false
        maxLabelWidth: 102
        iconSize: 18
        textColor: theme.colors.accent
    }

    readonly property string label: player.title && media.settings.showArtist && player.artist
        ? `${player.title} - ${player.artist}` : player.title || player.appName
    readonly property var app: audio.apps.find(entry => (player.appId !== "" && entry.appId === player.appId)
        || (player.process !== "" && entry.process.toLowerCase() === player.process.toLowerCase())) ?? null

    function time(seconds: real): string {
        const total = Math.max(0, Math.floor(seconds))
        const pad = value => String(value).padStart(2, "0")
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor(total % 3600 / 60)
        return hours > 0 ? `${hours}:${pad(minutes)}:${pad(total % 60)}` : `${minutes}:${pad(total % 60)}`
    }

    function placePopup() {
        if (!popup.manuallyPositioned)
            popup.placeOnMonitor(media, settings.popupGap, "center")
    }

    onXChanged: if (popup.visible) Qt.callLater(placePopup)
    onYChanged: if (popup.visible) Qt.callLater(placePopup)
    onWidthChanged: if (popup.visible) Qt.callLater(placePopup)
    onHeightChanged: if (popup.visible) Qt.callLater(placePopup)

    function openPopup() {
        audio.refreshApps()
        placePopup()
        popup.open()
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else
            openPopup()
    }

    readonly property bool shown: !settings.hideEmpty || player.available

    implicitWidth: shown ? row.implicitWidth : 0
    implicitHeight: shown ? row.implicitHeight : 0
    // Move the media control toward the tray without changing slot spacing.
    transform: Translate { x: 2 }
    visible: shown
    onVisibleChanged: if (!visible) popup.hide()
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: player.available ? `${player.appName}: ${player.title}` : ColorSchemes.translate("media.nothingPlaying")
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: popup.hide()

    readonly property NowPlaying player: (bar as Layouts.TopBarServices)?.mediaPlayer ?? localPlayer.createObject(media)
    Component {
        id: localPlayer
        NowPlaying {}
    }

    Binding {
        target: media.player
        property: "positionInterval"
        value: popup.visible ? 250 : 1000
    }

    LyricsController {
        id: lyrics
        player: media.player
        active: popup.visible && popup.showLyrics
    }

    readonly property AudioOutput audio: SharedOutput

    Connections {
        target: media.Window.window
        function onVisibleChanged() {
            if (!media.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) media.placePopup() }
        function onYChanged() { if (popup.visible) media.placePopup() }
    }

    MouseArea {
        id: mediaArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: media.togglePopup()
        onWheel: wheel => {
            const delta = wheel.angleDelta.y || wheel.angleDelta.x
            if (delta !== 0)
                player.switchSession(delta > 0 ? -1 : 1)
        }
    }

    BarInfoToolTip {
        bar: media.bar
        anchorItem: trackLabel
        maximumWidth: 208
        hoverRequested: mediaArea.containsMouse && !mediaArea.pressed && !popup.visible && player.available && text !== ""
        text: player.title || player.appName
        detail: player.title ? player.artist : ""
        extraContent: player.duration > 0 ? trackProgress : null

        Component {
            id: trackProgress

            RowLayout {
                id: previewTimeline

                readonly property real position: Math.max(0, Math.min(player.position, player.duration))
                readonly property real fraction: player.duration > 0 ? position / player.duration : 0

                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 4
                    radius: height / 2
                    color: media.settings.progressTrackColor

                    Rectangle {
                        width: parent.width * previewTimeline.fraction
                        height: parent.height
                        radius: height / 2
                        color: media.settings.accentColor
                    }
                }

                Label {
                    text: `${media.time(previewTimeline.position)} / ${media.time(player.duration)}`
                    font: media.settings.timeFont
                    color: media.settings.popupSecondaryTextColor
                }
            }
        }
    }

    Row {
        id: row
        height: parent.height
        spacing: 6

        Item {
            y: Math.round((parent.height - height) / 2) + (cover.visible ? 1 : 0)
            width: media.settings.showProgressRing ? media.settings.thumbnailSize + 5
                : media.settings.showThumbnail ? media.settings.thumbnailSize : media.settings.iconSize
            height: width
            Accessible.ignored: true

            BarIconHover {
                id: mediaHover
                theme: media.theme
                baseColor: media.settings.textColor
                hovered: mediaArea.containsMouse
            }

            Shape {
                id: progressRing
                readonly property real progress: visible && player.duration > 0
                    ? Math.min(1, Math.max(0, player.position / player.duration)) : 0

                anchors.fill: parent
                visible: media.settings.showProgressRing
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Qt.alpha(mediaHover.color, 0.24)
                    strokeWidth: 1.5
                    PathAngleArc {
                        centerX: progressRing.width / 2
                        centerY: progressRing.height / 2
                        radiusX: centerX - 1
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: 360
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: progressRing.progress > 0 ? mediaHover.color : "transparent"
                    strokeWidth: 1.5
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: progressRing.width / 2
                        centerY: progressRing.height / 2
                        radiusX: centerX - 1
                        radiusY: radiusX
                        startAngle: -90
                        sweepAngle: 360 * progressRing.progress
                    }
                }
            }

            Item {
                id: cover
                anchors.centerIn: parent
                width: media.settings.thumbnailSize
                height: width
                visible: thumbnail.status === Image.Ready
                opacity: mediaArea.containsMouse ? 0.78 : 1

                Behavior on opacity { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: coverCircle
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }

                Image {
                    id: thumbnail
                    anchors.fill: parent
                    source: media.settings.showThumbnail && media.shown ? player.thumbnail : ""
                    sourceSize: Qt.size(media.settings.thumbnailSize * 2, media.settings.thumbnailSize * 2)
                    fillMode: Image.PreserveAspectCrop
                }

                Rectangle {
                    id: coverCircle
                    anchors.fill: parent
                    radius: width / 2
                    visible: false
                    layer.enabled: true
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !cover.visible
                text: media.settings.icon
                color: mediaHover.color
                font.family: media.settings.iconFont.family
                font.weight: media.settings.iconFont.weight
                font.variableAxes: media.settings.iconFont.variableAxes
                font.pixelSize: media.settings.iconSize
            }
        }

        Label {
            id: trackLabel

            anchors.verticalCenter: parent.verticalCenter
            visible: player.available && media.bar.widgetText.Media && !media.bar.compactLabels
            text: titleMetrics.elidedText === media.label ? media.label
                : titleMetrics.elidedText.replace(/\s*(?:\u2026|\.{3})$/, "")
            textFormat: Text.PlainText
            color: mediaHover.color
            font: media.settings.font

            TextMetrics {
                id: titleMetrics
                font: trackLabel.font
                text: media.label
                elide: Text.ElideRight
                elideWidth: media.settings.maxLabelWidth
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: player.duration > 0 ? parent.width * Math.min(1, player.position / player.duration) : 0
        height: 2
        radius: 1
        visible: media.settings.showProgress && player.duration > 0
        color: media.settings.accentColor
    }

    component PlayerButton: Button {
        id: button

        property string glyph
        property bool active: false
        property bool primary: false
        property bool utility: false
        property color utilityInk: media.settings.popupSecondaryTextColor
        property int iconSize: primary ? media.settings.playIconSize : utility ? 24 : media.settings.controlIconSize
        property bool groupStart: false
        property bool groupEnd: false

        implicitWidth: primary ? 76 : utility ? 50 : 58
        implicitHeight: primary ? 60 : 48
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.42
        HoverHandler { cursorShape: button.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor }

        background: Rectangle {
            radius: button.primary && player.playing ? 17 : height / 2
            topLeftRadius: button.primary || button.groupStart ? radius : 8
            bottomLeftRadius: topLeftRadius
            topRightRadius: button.primary || button.groupEnd ? radius : 8
            bottomRightRadius: topRightRadius
            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            color: button.primary ? Qt.tint(media.settings.accentColor,
                Qt.alpha(media.settings.primaryGlyphColor, button.down ? 0.14 : button.hovered ? 0.08 : 0))
                : button.active ? Qt.tint(media.settings.tonalColor, Qt.alpha(media.settings.accentColor, 0.22))
                : button.hovered || button.down ? media.settings.buttonHoverColor
                : button.utility ? media.settings.popupCardColor : media.settings.tonalColor
            border.width: button.visualFocus ? 2 : 0
            border.color: button.primary ? media.settings.primaryGlyphColor : media.settings.accentColor
            scale: button.down ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            Rectangle {
                visible: button.active
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height - 9
                width: 4
                height: 4
                radius: 2
                color: media.settings.popupTextColor
            }
        }

        contentItem: Text {
            text: button.glyph
            renderType: Text.NativeRendering
            font.family: media.settings.popupIconFont.family
            font.weight: media.settings.popupIconFont.weight
            font.variableAxes: !button.utility
                ? Object.assign({}, media.settings.popupIconFont.variableAxes, { "FILL": 1 })
                : media.settings.popupIconFont.variableAxes
            font.pixelSize: button.iconSize
            color: button.primary ? media.settings.primaryGlyphColor
                : button.utility && !button.active ? button.utilityInk : media.settings.popupTextColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        dragHandle: showLyrics ? panelHeading : trackInfo
        Component.onCompleted: Qt.callLater(() => (media.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => media.openPopup(),
            () => triggerHover.hovered, () => panelHover.hovered, null))
        property real reveal: 0
        property bool showLyrics: false
        property real requestedVolume: -1
        property int sentVolume: -1
        readonly property string volumeTarget: media.app ? `${media.app.key}:${media.app.pid}` : ""
        readonly property real appVolume: requestedVolume >= 0 ? requestedVolume : media.app?.volume ?? 0
        readonly property int availableHeight: Math.max(0, popup.monitorHeight - media.height - 16)

        function adjustVolume(wheel: var) {
            const pixels = wheel.pixelDelta.y || wheel.pixelDelta.x
            const angle = wheel.angleDelta.y || wheel.angleDelta.x
            const delta = pixels ? pixels / 10 : angle / 40
            if (delta)
                queueVolume(appVolume + delta)
            wheel.accepted = delta !== 0
        }

        function queueVolume(value: real) {
            if (!media.app)
                return
            requestedVolume = Math.max(0, Math.min(100, value))
            if (!volumeFlush.running)
                volumeFlush.start()
        }

        function flushVolume() {
            if (requestedVolume < 0 || !media.app)
                return
            const level = Math.round(requestedVolume)
            if (level !== sentVolume) {
                sentVolume = level
                audio.setAppVolume(media.app.key, level)
            }
        }

        function clearVolume() {
            volumeFlush?.stop()
            requestedVolume = -1
            sentVolume = -1
        }

        onVolumeTargetChanged: clearVolume()
        title: ColorSchemes.translate("media.nowPlaying")
        width: Math.min(media.settings.popupWidth, media.Screen.width - 16)
        height: Math.min(320, availableHeight)
        onHeightChanged: { if (visible) media.placePopup() }
        anchor: media
        font: media.settings.popupFont
        theme: media.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: media.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: media.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                if (volumeFlush.running)
                    flushVolume()
                clearVolume()
                showLyrics = false
            }
        }

        PanelSurface {
            id: surface
            HoverHandler { id: panelHover }
            anchors.fill: parent
            radius: (media.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? media.settings.popupRadius
            border.width: (media.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: media.theme.popup.border
            color: ColorSchemes.popupSurface(media.settings.popupColor)
            // Active and inactive only, so disabled controls keep the style's dimmed colours
            palette.active.accent: media.settings.accentColor
            palette.inactive.accent: media.settings.accentColor
            progress: popup.reveal

            WheelHandler {
                enabled: !popup.showLyrics && !volumeBoxHover.hovered
                onWheel: event => {
                    const delta = event.angleDelta.y || event.angleDelta.x
                    if (delta !== 0)
                        player.switchSession(delta > 0 ? -1 : 1)
                }
            }

            Timer {
                id: volumeFlush
                interval: 24
                onTriggered: popup.flushVolume()
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 15
                    visible: popup.showLyrics
                    implicitHeight: 46
                    z: 1
                    onVisibleChanged: if (!visible) popup.pinned = false

                    Item {
                        id: panelHeading
                        anchors.left: sourceButton.right
                        anchors.right: lyricsPin.left
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        height: parent.height

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            spacing: 2
                            Text {
                                width: parent.width
                                text: player.title || ColorSchemes.translate("media.unknownTitle")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: media.settings.popupFont.family
                                font.pixelSize: 17
                                font.weight: Font.Bold
                                color: media.settings.popupTextColor
                            }
                            Text {
                                visible: popup.showLyrics && text.length > 0
                                width: parent.width
                                text: player.artist
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: media.settings.artistFont.family
                                font.pixelSize: 14
                                color: media.settings.popupSecondaryTextColor
                            }
                        }
                    }

                    Button {
                        id: sourceButton
                        y: 1
                        height: 34
                        width: height
                        padding: 0
                        hoverEnabled: true
                        Accessible.name: ColorSchemes.translate("media.backToCoverArt")
                        InternalToolTip {
                            theme: media.theme
                            requested: sourceButton.hovered && sourceButton.Accessible.name !== ""
                            delay: 500
                            text: sourceButton.Accessible.name
                        }
                        onClicked: {
                            popup.showLyrics = false
                            lyricsButton.forceActiveFocus(focusReason)
                        }

                        background: Rectangle {
                            radius: 13
                            color: sourceButton.hovered || sourceButton.down ? media.settings.popupHoverColor
                                : media.settings.tonalColor
                            border.width: sourceButton.visualFocus ? 2 : 0
                            border.color: media.settings.accentColor
                        }

                        contentItem: Item {
                            Text {
                                anchors.centerIn: parent
                                text: "\ue5c4"
                                color: media.settings.accentColor
                                font.family: media.settings.popupIconFont.family
                                font.weight: media.settings.popupIconFont.weight
                                font.variableAxes: media.settings.popupIconFont.variableAxes
                                font.pixelSize: 23
                            }
                        }
                    }

                    PopupPinButton {
                        id: lyricsPin
                        panelWindow: popup
                        anchors.right: parent.right
                        y: sourceButton.y
                        width: sourceButton.width
                        height: sourceButton.height
                        InternalToolTip {
                            theme: media.theme
                            requested: lyricsPin.hovered
                            delay: 500
                            text: lyricsPin.Accessible.name
                        }
                        buttonRadius: 13
                        focusWidth: 2
                    }
                }
                Rectangle {
                    id: headerCard
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 12
                    Layout.preferredHeight: 122
                    radius: 19
                    color: media.settings.popupCardColor
                    visible: !popup.showLyrics
                    Item {
                        id: trackInfo
                        anchors.left: parent.left
                        anchors.leftMargin: media.settings.imageSize + 30
                        anchors.right: parent.right
                        anchors.rightMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                        height: 96

                        Row {
                            anchors.top: parent.top
                            height: 28
                            spacing: 2
                            Repeater {
                                model: [7, 13, 9, 5]
                                Rectangle {
                                    required property int modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 2.5
                                    height: player.playing ? modelData : 4
                                    radius: 1.25
                                    color: media.settings.accentColor
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                leftPadding: 4
                                width: Math.max(0, trackInfo.width - 56)
                                text: player.appName || ColorSchemes.translate(player.playing ? "media.nowPlayingHeading" : "media.pausedHeading")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: media.settings.popupFont.family
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: media.settings.accentColor
                            }
                        }
                        Column {
                            y: 28 + (68 - height) / 2
                            width: parent.width
                            spacing: 1
                            Text {
                                id: trackTitle
                                width: parent.width
                                text: player.title || ColorSchemes.translate("media.unknownTitle")
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                color: media.settings.popupTextColor
                                font: titleSize.advanceWidth <= width ? media.settings.trackTitleFont : compactTitle.font
                                TextMetrics {
                                    id: titleSize
                                    text: trackTitle.text
                                    font: media.settings.trackTitleFont
                                }
                                FontMetrics {
                                    id: compactTitle
                                    font.family: media.settings.trackTitleFont.family
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 17
                                }
                            }
                            Text {
                                width: parent.width
                                text: player.artist || ColorSchemes.translate("media.unknownArtist")
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: media.settings.popupSecondaryTextColor
                                font: media.settings.artistFont
                            }
                        }
                    }
                    PlayerButton {
                        id: lyricsButton
                        utilityInk: media.theme.colors.accent
                        anchors.right: parent.right
                        anchors.rightMargin: 11
                        y: 11
                        width: 30
                        height: 30
                        groupStart: true
                        groupEnd: true
                        utility: true
                        iconSize: 19
                        glyph: "\uec0b"
                        Accessible.name: ColorSchemes.translate("media.showLyrics")
                        InternalToolTip {
                            theme: media.theme
                            requested: lyricsButton.hovered && lyricsButton.visible
                            delay: 500
                            text: lyricsButton.Accessible.name
                        }
                        onClicked: {
                            popup.showLyrics = true
                            sourceButton.forceActiveFocus(focusReason)
                        }
                    }
                }

                Item {
                    parent: headerCard
                    x: 13
                    anchors.verticalCenter: parent.verticalCenter
                    width: media.settings.imageSize
                    height: width
                    layer.enabled: popup.visible && visible && GraphicsInfo.api !== GraphicsInfo.Software
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: coverMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: art.status !== Image.Ready
                        radius: media.settings.imageRadius
                        color: media.settings.tonalColor

                        Text {
                            anchors.centerIn: parent
                            text: media.settings.popupIcons.cover
                            color: media.settings.popupTextColor
                            font.family: media.settings.popupIconFont.family
                            font.weight: media.settings.popupIconFont.weight
                            font.variableAxes: media.settings.popupIconFont.variableAxes
                            font.pixelSize: media.settings.coverIconSize
                            opacity: 0.5
                        }
                    }

                    Image {
                        id: art
                        anchors.fill: parent
                        source: popup.visible && !popup.showLyrics ? player.thumbnail : ""
                        sourceSize: Qt.size(media.settings.imageSize * 2, media.settings.imageSize * 2)
                        fillMode: Image.PreserveAspectCrop
                    }

                    Rectangle {
                        id: coverMask
                        anchors.fill: parent
                        radius: media.settings.imageRadius
                        visible: false
                        layer.enabled: popup.visible && !popup.showLyrics
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: player.available
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                lyricsButton.click()
                                return
                            }
                            player.openApp()
                            popup.close()
                        }
                    }
                }

                Item {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    Layout.rightMargin: 12
                    Layout.topMargin: 12
                    Layout.bottomMargin: 12
                    Layout.fillHeight: true
                    visible: popup.showLyrics

                    ColumnLayout {
                        anchors.fill: parent
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: lyrics.state !== "ready"
                            text: lyrics.state === "loading" ? ColorSchemes.translate("media.lookingForLyrics")
                                : lyrics.state === "instrumental" ? ColorSchemes.translate("media.instrumentalTrack")
                                : lyrics.state === "missing" ? ColorSchemes.translate("media.noLyricsFoundForThisTrack")
                                : lyrics.state === "error" ? ColorSchemes.translate("media.couldNotLoadLyrics")
                                : ColorSchemes.translate("media.theTrackNeedsATitleAnd")
                            color: media.settings.popupSecondaryTextColor
                            font: media.settings.popupFont
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            wrapMode: Text.WordWrap
                        }

                        Button {
                            Layout.alignment: Qt.AlignHCenter
                            visible: lyrics.state === "error"
                            text: ColorSchemes.translate("media.tryAgain")
                            onClicked: lyrics.refresh()
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: lyrics.state === "ready"

                            Loader {
                                anchors.fill: parent
                                active: lyrics.active && lyrics.state === "ready"
                                sourceComponent: LyricsView {
                                    controller: lyrics
                                    settings: media.settings
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                height: 14
                                gradient: Gradient {
                                    GradientStop { position: 0; color: surface.color }
                                    GradientStop { position: 1; color: Qt.alpha(surface.color, 0) }
                                }
                            }

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                height: 14
                                gradient: Gradient {
                                    GradientStop { position: 0; color: Qt.alpha(surface.color, 0) }
                                    GradientStop { position: 1; color: surface.color }
                                }
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: lyrics.wordTimed ? ColorSchemes.translate("media.wordSyncedLrclib")
                                : lyrics.synced ? ColorSchemes.translate("media.estimatedTimingLrclib") : "LRCLIB"
                            font.family: media.settings.timeFont.family
                            font.pixelSize: 10
                            color: media.settings.popupTertiaryTextColor
                        }
                    }
                }

                Item {
                    visible: !popup.showLyrics
                    Layout.fillHeight: true
                }

                Slider {
                    id: timeline
                    visible: !popup.showLyrics
                    property real pendingSeek: -1
                    Layout.fillWidth: true
                    Layout.leftMargin: 14
                    Layout.rightMargin: 14
                    implicitHeight: 26
                    padding: 0
                    from: 0
                    to: Math.max(player.duration, 1)
                    enabled: player.canSeek && player.duration > 0
                    onPressedChanged: {
                        if (pressed)
                            return
                        if (enabled && pendingSeek >= 0)
                            player.seek(pendingSeek)
                        pendingSeek = -1
                    }
                    onMoved: {
                        if (pressed)
                            pendingSeek = value
                        else
                            player.seek(value)
                    }
                    Accessible.name: ColorSchemes.translate("media.trackPosition")
                    background: Canvas {
                        id: progressTrack

                        readonly property real knobCenter: 6 + (width - 12) * timeline.visualPosition
                        readonly property bool shown: popup.visible && !popup.showLyrics
                        property real amplitude: shown && player.playing ? 4.3 : 0
                        property real phase: 0
                        Behavior on amplitude {
                            enabled: progressTrack.shown
                            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                        }
                        Timer {
                            running: progressTrack.shown && player.playing && progressTrack.knobCenter > 13
                            interval: 33
                            repeat: true
                            onTriggered: progressTrack.phase = (progressTrack.phase + 0.6) % 20
                        }
                        onPhaseChanged: requestPaint()
                        onAmplitudeChanged: if (shown) requestPaint()
                        onShownChanged: if (shown) requestPaint()
                        y: (timeline.height - height) / 2
                        width: timeline.width
                        height: 16
                        onKnobCenterChanged: if (shown) requestPaint()
                        onWidthChanged: requestPaint()

                        onPaint: {
                            const pen = getContext("2d")
                            const centerY = height / 2
                            const start = 6
                            const end = width - 6
                            const waveEnd = knobCenter - 7
                            const remainingStart = knobCenter + 7
                            pen.clearRect(0, 0, width, height)
                            pen.lineCap = "round"
                            pen.lineWidth = 4

                            if (remainingStart < end) {
                                pen.strokeStyle = media.settings.progressTrackColor
                                pen.beginPath()
                                pen.moveTo(remainingStart, centerY)
                                pen.lineTo(end, centerY)
                                pen.stroke()
                                pen.fillStyle = media.settings.accentColor
                                pen.beginPath()
                                pen.arc(end, centerY, 1.8, 0, Math.PI * 2)
                                pen.fill()
                            }

                            if (waveEnd > start) {
                                pen.strokeStyle = media.settings.accentColor
                                pen.beginPath()
                                pen.moveTo(start, centerY)
                                if (amplitude > 0) {
                                    for (let x = start + 1; x < waveEnd; ++x) {
                                        const fade = Math.min(1, (x - start) / 8, (waveEnd - x) / 8)
                                        pen.lineTo(x, centerY + Math.sin((x - start - phase) * Math.PI / 10) * amplitude * fade)
                                    }
                                }
                                pen.lineTo(waveEnd, centerY)
                                pen.stroke()
                            }
                        }

                        Connections {
                            target: media.settings
                            function onAccentColorChanged() { progressTrack.requestPaint() }
                            function onProgressTrackColorChanged() { progressTrack.requestPaint() }
                        }
                    }
                    handle: Item {
                        x: timeline.visualPosition * (timeline.width - 12)
                        y: (timeline.height - height) / 2
                        width: 12
                        height: 23

                        Rectangle {
                            anchors.centerIn: parent
                            width: timeline.pressed ? 5 : 4
                            height: parent.height - 3
                            radius: width / 2
                            color: timeline.enabled ? media.settings.accentColor : media.settings.progressTrackColor
                            border.width: timeline.visualFocus ? 1 : 0
                            border.color: media.settings.primaryGlyphColor
                        }
                    }
                }
                Binding {
                    target: timeline
                    property: "value"
                    value: popup.visible ? player.position : 0
                    when: !timeline.pressed
                }

                RowLayout {
                    visible: !popup.showLyrics
                    Layout.fillWidth: true
                    Layout.leftMargin: 18
                    Layout.rightMargin: 18
                    Text {
                        text: popup.visible ? media.time(player.duration > 0 ? Math.min(timeline.value, player.duration) : 0) : ""
                        color: media.settings.popupSecondaryTextColor
                        font: media.settings.timeFont
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: media.time(player.duration)
                        color: media.settings.popupSecondaryTextColor
                        font: media.settings.timeFont
                    }
                }

                Row {
                    id: actions
                    visible: !popup.showLyrics
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    Layout.bottomMargin: 61
                    spacing: 4
                    readonly property int sideWidth: player.canShuffle || player.canRepeat ? 112 : 74

                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        utility: true
                        groupStart: true
                        glyph: media.settings.popupIcons.shuffle
                        visible: player.canShuffle
                        active: player.shuffle
                        onClicked: player.toggleShuffle()
                        Accessible.name: player.shuffle ? ColorSchemes.translate("media.shuffleOn") : ColorSchemes.translate("media.shuffle")
                    }

                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        groupStart: !player.canShuffle
                        width: player.canShuffle ? 58 : actions.sideWidth
                        glyph: media.settings.popupIcons.previous
                        enabled: player.canPrevious
                        onClicked: player.previous()
                        Accessible.name: ColorSchemes.translate("media.previous")
                    }
                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        primary: true
                        glyph: player.playing ? media.settings.popupIcons.pause : media.settings.popupIcons.play
                        enabled: player.canPlayPause
                        onClicked: player.playPause()
                        Accessible.name: player.playing ? ColorSchemes.translate("common.pause") : ColorSchemes.translate("common.play")
                    }
                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        groupEnd: !player.canRepeat
                        width: player.canRepeat ? 58 : actions.sideWidth
                        glyph: media.settings.popupIcons.next
                        enabled: player.canNext
                        onClicked: player.next()
                        Accessible.name: ColorSchemes.translate("media.next")
                    }
                    PlayerButton {
                        anchors.verticalCenter: parent.verticalCenter
                        groupEnd: true
                        utility: true
                        glyph: player.repeat === "track" ? media.settings.popupIcons.repeatOne : media.settings.popupIcons.repeat
                        visible: player.canRepeat
                        active: player.repeat !== "none"
                        onClicked: player.cycleRepeat()
                        Accessible.name: player.repeat === "none" ? ColorSchemes.translate("media.repeatOff")
                            : player.repeat === "track" ? ColorSchemes.translate("media.repeatTrack") : ColorSchemes.translate("media.repeatPlaylist")
                    }
                }
            }

            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 13
                width: parent.width - 28
                height: 34
                radius: height / 2
                color: media.settings.popupCardColor
                visible: !popup.showLyrics
                enabled: media.app !== null
                opacity: enabled ? 1 : 0.5

                HoverHandler { id: volumeBoxHover }

                WheelHandler {
                    target: null
                    blocking: true
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => popup.adjustVolume(event)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 4
                    anchors.rightMargin: 12
                    spacing: 6

                    PlayerButton {
                        id: volumeButton
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        utility: true
                        groupStart: true
                        groupEnd: true
                        glyph: media.app?.muted ? "\ue04f" : "\ue050"
                        Accessible.name: ColorSchemes.translate("common.volume")
                        Accessible.description: ColorSchemes.translate("media.rightClickToMuteOrUnmute")
                        onClicked: if (media.app) audio.setAppMuted(media.app.key, !media.app.muted)
                        TapHandler {
                            acceptedButtons: Qt.RightButton
                            onTapped: volumeButton.click()
                        }
                    }
                    Slider {
                        id: volumeSlider

                        Layout.fillWidth: true
                        implicitHeight: 24
                        padding: 0
                        from: 0
                        to: 100
                        onMoved: popup.queueVolume(value)
                        Accessible.name: ColorSchemes.translate("common.volumeFor").arg(player.appName)

                        background: Rectangle {
                            x: 3
                            y: (volumeSlider.height - height) / 2
                            width: volumeSlider.width - 6
                            height: 6
                            radius: height / 2
                            color: media.settings.progressTrackColor
                            Rectangle {
                                width: volumeSlider.position * parent.width
                                height: parent.height
                                radius: height / 2
                                color: media.settings.accentColor
                                opacity: media.app?.muted ? 0.42 : 1
                                Behavior on width {
                                    enabled: !volumeSlider.pressed
                                    NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                                }
                            }
                        }

                        handle: Rectangle {
                            x: volumeSlider.visualPosition * (volumeSlider.width - width)
                            y: (volumeSlider.height - height) / 2
                            width: 4
                            height: 14
                            radius: width / 2
                            color: media.settings.accentColor
                            scale: volumeSlider.pressed ? 1.15 : 1
                            Behavior on x {
                                enabled: !volumeSlider.pressed
                                NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
                            }
                        }

                        Binding {
                            target: volumeSlider
                            property: "value"
                            value: popup.appVolume
                            when: !volumeSlider.pressed
                        }
                    }

                    Text {
                        Layout.preferredWidth: Math.max(volumeLabelWidth.advanceWidth, implicitWidth)
                        horizontalAlignment: Text.AlignRight
                        text: !media.app ? "—" : media.app.muted ? ColorSchemes.translate("common.muted") : ColorSchemes.translate("format.percent").arg(Math.round(volumeSlider.value))
                        color: media.settings.accentColor
                        font: media.settings.timeFont

                        TextMetrics {
                            id: volumeLabelWidth
                            font: media.settings.timeFont
                            text: "100%"
                        }
                    }
                }
            }
        }
    }
}
