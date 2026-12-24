pragma ComponentBehavior: Bound

import QtQuick
import Yasb

Process {
    id: service

    required property var baseCommand
    required property var readArguments
    readonly property string readKey: readArguments.join("|")
    property var state: ({})
    property string readingGroup: ""
    property var readAt: ({})
    readonly property Timer refresh: Timer {
        interval: 7000
        onTriggered: service.read(true)
    }
    // Coalesce short page transitions, never user actions or periodic refreshes.
    readonly property Timer navigation: Timer {
        interval: 150
        onTriggered: service.read()
    }
    property string actingOn: ""
    property string feedbackSource: ""
    property string feedbackTarget: ""
    property var feedback: null
    property var argumentsForJob: []

    function fresh(name: string): bool {
        const age = Date.now() - (readAt[name] ?? 0)
        return age >= 0 && age < 3000
    }

    function read(force = false) {
        if (running || !readKey)
            return
        let args = readArguments
        if (!force && args[0] === "Connectivity") {
            const missing = args[2].split(",").filter(name => !fresh(name))
            if (!missing.length)
                return
            args = ["Connectivity", "-Features", missing.join(",")]
        } else if (!force && fresh(args[0])) {
            return
        }
        navigation.stop()
        refresh.stop()
        readingGroup = readKey
        argumentsForJob = args
        run()
    }

    function act(feature: string, action: string, id: string) {
        if (running)
            return
        navigation.stop()
        refresh.stop()
        readAt = ({})
        feedback = null
        feedbackSource = feature
        feedbackTarget = id
        // Actions return the updated state for their own page.
        readingGroup = readKey
        actingOn = feature
        argumentsForJob = action ? [feature, "-Action", action] : [feature]
        if (id)
            argumentsForJob = argumentsForJob.concat([feature === "Tools" ? "-Tool" : "-ProfileId", id])
        run()
    }

    function complete(result: var) {
        const actionFinished = actingOn !== ""
        const networkRead = !actionFinished && argumentsForJob[0] === "Connectivity"
        if (networkRead) {
            const now = Date.now()
            for (const name of argumentsForJob[2].split(",")) {
                const value = result?.[name]
                // An inactive Windows service is a known state, unlike a failed read.
                const valid = name === "vpn" ? typeof value?.profiles?.length === "number" && !value.partial
                        && Array.from(value.profiles).every(profile => ["Connected", "Disconnected"].includes(profile.status))
                    : name === "hotspot" ? !value?.error && (["On", "Off"].includes(value?.state)
                        || ["serviceInactive", "noConnection", "unsupported"].includes(value?.reason))
                    : typeof value === "boolean"
                readAt[name] = valid ? now : 0
            }
        }
        if (!networkRead && !actionFinished) {
            const valid = ["Keyboard", "Magnifier", "Narrator"].every(name => ["On", "Off"].includes(result?.tools?.[name]))
            readAt[readingGroup] = valid ? Date.now() : 0
        }
        if (actionFinished) {
            feedback = result?.operation?.requested ? null : result?.operation ?? { error: "tileReadFailed" }
            if (!result) {
                const key = actingOn.toLowerCase()
                state = Object.assign({}, state, { [key]: null })
            }
            actingOn = ""
        }
        if (result)
            state = Object.assign({}, state, result)
        else if (networkRead) {
            const next = Object.assign({}, state)
            for (const name of argumentsForJob[2].split(","))
                next[name] = null
            state = next
        } else if (!actionFinished) {
            state = Object.assign({}, state, { tools: null })
        }
        if (readKey)
            refresh.restart()
        if (readKey && !navigation.running && (readKey !== readingGroup || (!result && actionFinished)))
            Qt.callLater(read)
    }

    onReadKeyChanged: {
        if (!readKey) {
            navigation.stop()
            refresh.stop()
        } else {
            if (!running && !refresh.running)
                refresh.start()
            navigation.restart()
        }
    }
    command: [...baseCommand, ...argumentsForJob]
    format: "json"
    timeout: 60000
    onFinished: complete(data)
    onFailed: complete(null)
}
