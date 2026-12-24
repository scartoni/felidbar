pragma Singleton

import QtQml
import Yasb
import Yasb.Common
import "../TopBarConfig.js" as BarConfig

// DataFolder derives its namespace from the directory declaring it.
QtObject {
    readonly property DataFolder folder: DataFolder {}
    readonly property string configOutput: "config.yaml"
    readonly property bool exportOnly: configOutput !== "config.yaml"
    property var proposal: null
    readonly property bool recoveryReady: proposal !== null
    property bool recoveryFailed: false

    // Check only IDs already in the saved profile. Never enumerate folders or
    // start a process at startup. Windows resolves file names case-insensitively.
    function installedWidget(id: string): bool {
        if (!BarConfig.externalId(id))
            return false
        const dir = "widgets/" + id + "/"
        if (!FileStore.exists(dir + id.split(".")[1] + ".qml"))
            return false
        const manifest = dir + "manifest.json"
        if (!FileStore.exists(manifest))
            return true
        try {
            return JSON.parse(FileStore.read(manifest)).id.toLowerCase() === id.toLowerCase()
        } catch (error) {
            return false
        }
    }

    function resolveRecovery(restore: bool): bool {
        const request = proposal
        if (!request)
            return false
        const path = file("layout.json")
        if (FileStore.read("config.yaml") !== request.original
                || FileStore.exists(path) !== request.exists
                || (request.exists && FileStore.read(path) !== request.raw)
                || FileStore.read("manifest.json") !== request.manifest) {
            recoveryFailed = true
            return false
        }
        if (restore && (request.external.some(id => !installedWidget(id))
                || !writeChecked(request.updated, request.original))) {
            recoveryFailed = true
            return false
        }
        proposal = null
        recoveryFailed = false
        // Declining a legacy YAML conversion leaves its profile untouched.
        if (!restore && request.legacy)
            return true
        const profile = BarConfig.layoutProfile(restore ? request.updated : request.original, "primary-bar")
        if (profile)
            remember(path, request.raw, request.version, profile)
        return true
    }

    function remember(path: string, raw: string, version: int, profile: var) {
        const next = JSON.stringify({ schema: 1, version, topOnly: true, pending: false, profile })
        if (next !== raw && (FileStore.exists(path) ? FileStore.read(path) : "") === raw && !FileStore.write(path, next))
            console.warn("Felidbar: could not save the layout profile")
    }

    function syncLayout(name: string) {
        if (name !== "primary-bar" || !FileStore.exists("manifest.json"))
            return
        const path = file("layout.json")
        const exists = FileStore.exists(path)
        const raw = exists ? FileStore.read(path) : ""
        const manifestText = FileStore.read("manifest.json")
        let manifest, saved
        try {
            manifest = JSON.parse(manifestText)
            saved = exists ? JSON.parse(raw) : null
        } catch (error) {
            console.warn("Felidbar: invalid manifest or layout profile")
            return
        }
        const version = manifest?.version
        if (manifest?.id !== "scartoni.felidbar" || !Number.isSafeInteger(version)
                || (exists && (saved?.schema !== 1 || !Number.isSafeInteger(saved.version) || saved.version > version)))
            return
        const original = FileStore.read("config.yaml")
        const text = BarConfig.upgradeLayout(original, name)
        if (!text)
            return
        const profile = BarConfig.layoutProfile(text, name)
        if (!profile)
            return
        // The first v1 build shipped a different layout under the same catalog version.
        const previousV1 = version === 1 && saved?.version === 1 && !saved.released
        // Earlier v2 downloads used separate weather, clock and task widgets.
        const splitWidgets = version === 2 && saved?.version === 2
            && Array.isArray(saved.profile?.groups)
            && saved.profile.groups.some(group => Array.isArray(group)
                && group.some(item => ["Weather", "Clock", "Todo"].includes(item?.name)))
        const legacyLayout = saved && (saved.profile?.edge !== "top" || saved.topOnly !== true)
        const savedAddons = Array.isArray(saved?.profile?.groups) && saved.profile.groups.some(group =>
            Array.isArray(group) && group.some(item => BarConfig.externalId(item?.name)))
        const external = []
        let updated = text
        if (original === text && saved && (saved.version < version || saved.pending || previousV1 || splitWidgets || legacyLayout || savedAddons)) {
            // Never merge a saved profile into a custom configuration.
            const template = FileStore.exists("layouts/defaults.yaml") ? "layouts/defaults.yaml" : "tools/config.yaml.in"
            if (!FileStore.exists(template))
                return
            if (original.replace(/\r\n/g, "\n") === FileStore.read(template).replace(/\r\n/g, "\n")) {
                updated = BarConfig.mergeLayout(text, name, saved.profile, id => {
                    if (!installedWidget(id))
                        return false
                    external.push(id)
                    return true
                })
                if (!updated || !BarConfig.layoutProfile(updated, name))
                    return
                // With only unavailable addons, keep the original profile for a later reinstall.
                if (savedAddons && !external.length && updated === original)
                    return
            }
        }
        if (updated !== original) {
            proposal = { original, updated, raw, exists, version, manifest: manifestText, external, legacy: original !== text }
            recoveryFailed = false
            return
        }
        if (!proposal && FileStore.read("config.yaml") === original)
            remember(path, raw, version, profile)
    }

    function saveConfig(text: string, original: string): bool {
        return !recoveryReady && writeChecked(text, original)
    }

    function writeChecked(text: string, original: string): bool {
        if (!original || !text || FileStore.read(configOutput) !== original)
            return false
        return text === original || FileStore.write(configOutput, text)
    }

    function file(relative: string): string {
        return folder.file(relative)
    }
}
