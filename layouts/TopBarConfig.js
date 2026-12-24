.pragma library

// Saved profiles, label overrides and pill links use the original preference keys.
const felidWidgets = new Set([
    "FelidActiveWindow", "FelidAudioVisualizer", "FelidClock", "FelidDay", "FelidControlCenter",
    "FelidHardwareMonitor", "FelidKomorebiLayout", "FelidKomorebiWorkspaces", "FelidMedia",
    "FelidNotifications", "FelidPowerMenu", "FelidQuickLaunch", "FelidSystray", "FelidSystemUpdates",
    "FelidVolume", "FelidWallpapers", "FelidWeather"
])

function preferenceKey(id) {
    if (id === "NotesAndTasks" || id === "FelidNotesAndTasks" || id === "FelidNotes")
        return "Notes"
    if (id === "FelidTodo")
        return "Todo"
    if (id === "FelidClipboardHistory")
        return "local.clipboardhistory"
    return felidWidgets.has(id) ? id.slice(5) : id
}

function textDefaults() {
    return {
        ActiveWindow: true, Clock: true,
        KomorebiLayout: true, Media: true, Notes: false, Notifications: true,
        SystemUpdates: false, Volume: true, Weather: true
    }
}

function textKey(name) {
    return "horizontal:" + name
}

function widgetText(overrides) {
    const labels = textDefaults()
    for (const name of Object.keys(labels)) {
        const value = overrides[textKey(name)]
        if (typeof value === "boolean")
            labels[name] = value
    }
    return labels
}

// Store only exceptions to the original pairs, independent of order and position.
const tools = ["Notes", "local.clipboardhistory", "Wallpapers"]
const defaultPairs = ["KomorebiLayout|KomorebiWorkspaces", "AudioVisualizer|Media", "Media|Volume"]

function linkKey(a, b) {
    return a < b ? a + "|" + b : b + "|" + a
}

function linked(a, b, overrides) {
    const key = linkKey(a, b)
    const standard = defaultPairs.includes(key) || (tools.includes(a) && tools.includes(b))
    return standard !== overrides.includes(key)
}

function namedBar(text, name) {
    if (!/^[a-zA-Z0-9_-]+$/.test(name))
        return null
    const bars = /^bars:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^[ \t]+[^\r\n]*\r?\n?|^#[^\r\n]*\r?\n?|^\r?\n)*)/m.exec(text)
    if (!bars)
        return null
    const bar = new RegExp("^  " + name
        + ":[ \\t]*(?:#[^\\r\\n]*)?\\r?\\n((?:^ {4}[^\\r\\n]*\\r?\\n?|^[ \\t]*(?:#[^\\r\\n]*)?\\r?\\n)*)", "m").exec(bars[1])
    if (!bar)
        return null
    return {
        body: bar[1],
        offset: bars.index + bars[0].length - bars[1].length + bar.index + bar[0].length - bar[1].length
    }
}

function systemOptions(text, name) {
    const newline = text.includes("\r\n") ? "\r\n" : "\n"
    const bar = namedBar(text, name)
    let screens = null
    if (bar) {
        const headers = bar.body.match(/^ {4}(?:screens|"screens"|'screens')[ \t]*:/gm) ?? []
        if (headers.length === 0) {
            screens = { value: "all", token: "", offset: bar.offset, prefix: "    screens:" + newline + "      - ", suffix: newline }
        } else if (headers.length === 1) {
            const inline = /^( {4}(?:screens|"screens"|'screens')[ \t]*:[ \t]*\[[ \t]*)(primary|"primary"|'primary'|"\*\*?"|'\*\*?')[ \t]*\][ \t]*(?:#[^\r\n]*)?\r?$/m
            const block = /^ {4}(?:screens|"screens"|'screens')[ \t]*:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {5,}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
            const item = /^( {6}-[ \t]+)(primary|"primary"|'primary'|"\*\*?"|'\*\*?')[ \t]*(?:#[^\r\n]*)?\r?$/m
            const list = block ? block[1] : ""
            const entry = block ? item.exec(list) : inline.exec(bar.body)
            if (entry && (!block || list.replace(item, "").split(/\r?\n/).every(line => /^[ \t]*(?:#.*)?$/.test(line)))) {
                const start = block ? block.index + block[0].length - list.length : 0
                const token = entry[2]
                const offset = bar.offset + start + entry.index + entry[1].length
                screens = { value: token.includes("primary") ? "primary" : "all", token: token, offset: offset }
            }
        }
    }

    const updateHeaders = text.match(/^(?:update_check|"update_check"|'update_check')[ \t]*:/gm) ?? []
    const update = /^((?:update_check|"update_check"|'update_check')[ \t]*:[ \t]*)(true|false)[ \t]*(?:#[^\r\n]*)?\r?$/m.exec(text)
    const barsOffset = text.search(/^bars[ \t]*:/m)
    const updates = updateHeaders.length === 1 && update
        ? { value: update[2] === "true", token: update[2], offset: update.index + update[1].length }
        : updateHeaders.length === 0 && barsOffset >= 0
            ? { value: true, token: "", offset: barsOffset, prefix: "update_check: ", suffix: newline }
            : null
    return { screens: screens, updates: updates }
}

function withSystemOptions(text, current, screens, updates) {
    const edits = []
    if (current.screens && screens !== current.screens.value)
        edits.push({ field: current.screens, token: screens === "primary" ? "primary" : '"*"' })
    if (current.updates && updates !== current.updates.value)
        edits.push({ field: current.updates, token: String(updates) })
    for (const { field, token } of edits.sort((a, b) => b.field.offset - a.field.offset)) {
        text = text.slice(0, field.offset) + (field.prefix ?? "") + token + (field.suffix ?? "")
            + text.slice(field.offset + field.token.length)
    }
    return text
}

var disabledMarker = "# yasb-disabled: "
var widgetLine = /^( {8})(# yasb-disabled: )?(-[ \t]+(["']?)([A-Za-z0-9_.-]+)\4(?:[ \t]+#[^\r]*)?[ \t]*)(\r?)$/
var slotLine = /^( {6}(["']?)(left|center|right)\2:)([ \t]+\[\])?([ \t]*(?:#[^\r]*)?)(\r?)$/
var slotNames = ["left", "center", "right"]
var marginKeys = ["top", "bottom", "left", "right"]

function marginLine(key) {
    return new RegExp("^( {6}(?:" + key + "|'" + key + "'|\"" + key + "\"):[ \\t]*)(\\d+)([ \\t]*(?:#[^\\r\\n]*)?)(\\r?)$", "m")
}

// Preserve comments and line endings instead of serializing the whole configuration.
function margins(text, name) {
    const bar = namedBar(text, name)
    const block = bar && /^    margin:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {6}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
    if (!block)
        return null
    const values = {}
    for (const key of marginKeys) {
        const line = marginLine(key).exec(block[1])
        if (!line || !Number.isSafeInteger(Number(line[2])))
            return null
        values[key] = Number(line[2])
        // Early previews included the Windows taskbar in the bottom margin.
        if (key === "bottom") {
            values.bottom -= Number(/ # yasb-workarea:(\d+)$/.exec(line[3])?.[1] ?? 0)
            if (values.bottom < 0)
                return null
        }
    }
    const offset = bar.offset + block.index + block[0].length - block[1].length
    return { text, offset, body: block[1], values }
}

function withMargins(current, values) {
    let body = current.body
    marginKeys.forEach((key, index) => {
        body = body.replace(marginLine(key), (_, prefix, value, suffix, newline) => {
            const comment = key === "bottom" ? suffix.replace(/ # yasb-workarea:\d+$/, "") : suffix
            return prefix + values[index] + comment + newline
        })
    })
    return current.text.slice(0, current.offset) + body + current.text.slice(current.offset + current.body.length)
}

var topEdge = /^    edge:[ \t]*(["']?)top\1[ \t]*(?:#[^\r\n]*)?\r?$/m

function topMargins(edge, values) {
    const side = edge === "left" || edge === "right"
    const opposite = { top: "bottom", bottom: "top", left: "right", right: "left" }
    return [edge, opposite[edge], side ? "top" : "left", side ? "bottom" : "right"].map(key => values?.[key])
}

// Upgrade only the known Felidbar block. Keep unrelated settings and other bars byte-for-byte.
function upgradeLayout(text, name) {
    const bar = namedBar(text, name)
    const field = /^(    edge:[ \t]*(["']?))(top|bottom|left|right)(?=\2[ \t]*(?:#[^\r\n]*)?\r?$)/m
    const edge = bar && field.exec(bar.body)?.[3]
    if (!edge || (bar.body.match(/^    edge:/gm) ?? []).length !== 1)
        return null
    if (edge !== "top") {
        const margin = margins(text, name)
        if (!margin)
            return null
        let body = bar.body.replace(field, "$1top")
        if (edge !== "bottom") {
            body = body.replace(/^    widgets:[^\r\n]*\r?\n(?:^ {6}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*/m,
                block => block.replace(/^( {6}(["']?))(top|bottom)(?=\2:)/gm,
                    (_, prefix, quote, slot) => prefix + (slot === "top" ? "left" : "right")))
        }
        text = text.slice(0, bar.offset) + body + text.slice(bar.offset + bar.body.length)
        text = withMargins(margins(text, name), topMargins(edge, margin.values))
    }
    const block = widgetBlock(text, name)
    if (!block)
        return null
    const groups = block.groups.map(group => group.entries.slice())
    const entries = [].concat(...groups)
    if (new Set(entries.map(entry => entry.name)).size !== entries.length)
        return null
    let combined = false
    for (const [id, first, second] of [["Day", "Clock", "Weather"], ["NotesAndTasks", "Notes", "Todo"]]) {
        const pair = [first, second].map(key => entries.find(entry => entry.widgetId === key)).filter(Boolean)
        if (!pair.length)
            continue
        if (entries.some(entry => entry.widgetId === id))
            return null
        const anchor = pair.find(entry => entry.enabled) ?? pair[0]
        block.lines[anchor.index] = block.lines[anchor.index].replace(anchor.widgetId, id)
        for (let i = 0; i < groups.length; ++i)
            groups[i] = groups[i].filter(entry => entry === anchor || !pair.includes(entry))
        combined = true
    }
    return combined ? withWidgets(text, block, groups, {}) : text
}

function layoutProfile(text, name) {
    const block = widgetBlock(text, name)
    const margin = margins(text, name)
    const system = systemOptions(text, name)
    if (!block || !margin || !system.screens || !system.updates)
        return null
    const groups = block.groups.map(group => group.entries.map(entry => ({ name: entry.name, enabled: entry.enabled })))
    const ids = [].concat(...groups).map(entry => entry.name)
    if (new Set(ids).size !== ids.length)
        return null
    return { edge: "top", margins: margin.values, screens: system.screens.value, updates: system.updates.value, groups }
}

function externalId(id) {
    return typeof id === "string" && /^[a-z0-9_-]+\.[a-z0-9_-]+$/i.test(id)
        && id.toLowerCase() !== "local.clipboardhistory"
}

function mergeLayout(text, name, profile, installed) {
    const current = layoutProfile(text, name)
    if (!current || !marginKeys.includes(profile?.edge)
            || !["all", "primary"].includes(profile.screens) || typeof profile.updates !== "boolean"
            || !Array.isArray(profile.groups) || profile.groups.length !== 3 || !profile.groups.every(Array.isArray))
        return null
    // Map older profiles to top, opposite, start and end without changing widget order.
    const values = topMargins(profile.edge, profile.margins)
    if (!values.every(value => Number.isSafeInteger(value) && value >= 0))
        return null
    const block = widgetBlock(text, name)
    const available = new Map()
    for (const group of block.groups)
        for (const entry of group.entries)
            available.set(entry.name, entry)

    const selection = {}
    const seen = new Set()
    const groups = [[], [], []]
    // Prefer the Notes position unless only Tasks was enabled in the saved profile.
    const savedWidgets = [].concat(...profile.groups)
    const external = new Set()
    let nextIndex = -1
    const savedClock = savedWidgets.find(item => item?.name === "Clock")
    const savedWeather = savedWidgets.find(item => item?.name === "Weather")
    const dayAnchor = savedWidgets.find(item => item?.name === "Day")
        ?? (savedClock?.enabled || !savedWeather?.enabled ? savedClock ?? savedWeather : savedWeather)
    const notes = savedWidgets.find(item => item?.name === "Notes")
    const todo = savedWidgets.find(item => item?.name === "Todo")
    const useTodo = !notes || (!notes.enabled && todo?.enabled)
    for (let i = 0; i < groups.length; ++i) {
        for (const saved of profile.groups[i]) {
            if (typeof saved?.name !== "string" || typeof saved.enabled !== "boolean" || seen.has(saved.name))
                return null
            seen.add(saved.name)
            if ((saved.name === "Notes" && useTodo) || (saved.name === "Todo" && !useTodo))
                continue
            if ((saved.name === "Clock" || saved.name === "Weather") && saved !== dayAnchor)
                continue
            let entry = available.get(saved === dayAnchor ? "Day" : saved.name === "Todo" ? "Notes" : saved.name)
            if (externalId(saved.name)) {
                const key = saved.name.toLowerCase()
                if (external.has(key))
                    return null
                external.add(key)
                if (!entry && installed?.(saved.name))
                    entry = { index: nextIndex--, name: saved.name, widgetId: saved.name, enabled: saved.enabled }
            }
            if (entry) {
                groups[i].push(entry)
                selection[entry.index] = saved.enabled
            }
        }
    }
    if (dayAnchor)
        seen.add("Day")
    if (todo)
        seen.add("Notes")
    // Anchor new widgets to the next surviving neighbor in their default slot.
    block.groups.forEach((group, i) => {
        const target = groups[i]
        let next = target.length
        for (let j = group.entries.length - 1; j >= 0; --j) {
            const entry = group.entries[j]
            if (!seen.has(entry.name))
                target.splice(next, 0, entry)
            else if (target.includes(entry))
                next = target.indexOf(entry)
        }
    })
    let result = withWidgets(text, block, groups, selection)
    const margin = result && margins(result, name)
    if (!margin)
        return null
    result = withMargins(margin, values)
    result = withSystemOptions(result, systemOptions(result, name), profile.screens, profile.updates)
    return layoutProfile(result, name) ? result : null
}

function widgetBlock(text, name) {
    const bar = namedBar(text, name)
    if (!bar || !topEdge.test(bar.body))
        return null
    const block = bar && /^    widgets:[ \t]*(?:#[^\r\n]*)?\r?\n((?:^ {6}[^\r\n]*\r?\n?|^[ \t]*(?:#[^\r\n]*)?\r?\n)*)/m.exec(bar.body)
    if (!block)
        return null

    const lines = block[1].split("\n")
    const slots = {}
    let current = null
    for (let index = 0; index < lines.length; ++index) {
        const header = slotLine.exec(lines[index])
        if (header) {
            const slot = header[3]
            if (slots[slot])
                return null
            current = { index: index, empty: !!header[4], entries: [] }
            slots[slot] = current
            continue
        }
        const widget = widgetLine.exec(lines[index])
        if (widget && current) {
            if (current.empty && !widget[2])
                return null
            current.entries.push({ index: index, widgetId: widget[5], name: preferenceKey(widget[5]), enabled: !widget[2] })
        } else if (!/^[ \t]*(?:#[^\r]*)?\r?$/.test(lines[index])
                || lines[index].trim().startsWith(disabledMarker.trim())) {
            return null
        }
    }
    const groups = slotNames.map(slot => slots[slot])
    if (Object.keys(slots).length !== 3 || groups.some(group => !group || group.empty === group.entries.some(widget => widget.enabled)))
        return null

    return {
        body: block[1], lines: lines, groups: groups,
        offset: bar.offset + block.index + block[0].length - block[1].length
    }
}

function withWidgets(text, block, groups, selection) {
    const lines = block.lines.slice()
    const edits = block.groups.map((group, index) => ({
        group: group, entries: groups[index]
    })).sort((a, b) => b.group.index - a.group.index)

    for (const { group, entries } of edits) {
        const header = slotLine.exec(lines[group.index])
        const hasEnabled = entries.some(entry => selection[entry.index] ?? entry.enabled)
        if (group.empty === hasEnabled) {
            lines[group.index] = header[1] + (hasEnabled ? "" : " []") + header[5] + header[6]
        }

        // Reuse existing list positions so standalone YAML comments stay in place.
        const reordered = entries.map(entry => {
            const enabled = selection[entry.index] ?? entry.enabled
            if (entry.index < 0)
                return "        " + (enabled ? "" : disabledMarker) + "- " + entry.widgetId
            const line = widgetLine.exec(block.lines[entry.index])
            return line[1] + (enabled ? "" : disabledMarker) + line[3]
        })
        for (let index = 0; index < group.entries.length; ++index) {
            const position = group.entries[index].index
            const ending = block.lines[position].endsWith("\r") ? "\r" : ""
            lines[position] = index < reordered.length ? reordered[index] + ending : null
        }
        const overflow = reordered.slice(group.entries.length)
        if (overflow.length > 0) {
            const last = group.entries.length > 0 ? group.entries[group.entries.length - 1].index : group.index
            const ending = header[6] || (block.body.includes("\r\n") ? "\r" : "")
            if (last === block.lines.length - 1)
                lines[last] += ending
            lines.splice(last + 1, 0, ...overflow.map(line => line + ending))
        }
    }
    let body = lines.filter(line => line !== null).join("\n")
    if (!block.body.endsWith("\n"))
        body = body.replace(/\r?\n?$/, "")
    return text.slice(0, block.offset) + body + text.slice(block.offset + block.body.length)
}
