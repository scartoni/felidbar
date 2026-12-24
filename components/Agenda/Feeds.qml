pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtQml.WorkerScript
import Yasb
import "../../layouts/scartoni.felidbar" as Addon

QtObject {
    id: feeds
    readonly property string path: Addon.Storage.file("Clock/calendars.json")
    property string original: FileStore.read(path)
    property var sources: readSources()
    property var results: ({})
    property var failures: ({})
    property var loaded: ({})
    property var checked: ({})
    property var queue: []
    property var cacheQueue: []
    property var job: null
    property int sequence: 0
    readonly property string pending: job?.id ?? ""
    property var request: null
    property string errorKey: ""
    property int revision: 0
    property real from: 0
    property real to: 0
    readonly property var next: {
        let first = null
        for (const item of sources) {
            const event = results[item.id]?.next
            if (item.visible && event && (!first || event.start < first.start))
                first = event
        }
        return first
    }
    readonly property TimeZones zones: TimeZones {}
    readonly property Timer timeout: Timer {
        interval: 15000
        onTriggered: {
            if (!feeds.job)
                return
            if (feeds.job.phase === "initialization")
                feeds.resetWorker()
            feeds.finish("timeout")
        }
    }
    readonly property Timer poll: Timer {
        interval: 900000
        repeat: true
        running: feeds.sources.some(c => c.visible)
        onTriggered: feeds.refresh(true)
    }
    readonly property Component factory: Component {
        WorkerScript {
            id: instance
            source: Qt.resolvedUrl("CalendarEntry.mjs")
            onMessage: reply => {
                if (feeds.worker === instance)
                    feeds.receive(reply)
            }
        }
    }
    property var worker: null
    property bool initialized: false

    Component.onDestruction: {
        job = null
        worker = null
        const xhr = request
        request = null
        xhr?.abort()
    }

    function readSources(): var {
        if (!FileStore.exists(path))
            return []
        try {
            const list = JSON.parse(original)
            if (Array.isArray(list) && list.length <= 8 && list.every(c => c && /^[0-9]+$/.test(c.id)
                    && typeof c.name === "string" && typeof c.url === "string" && valid(c.url)
                    && typeof c.visible === "boolean" && Number.isInteger(c.color) && c.color >= 0 && c.color < 4))
                return list
        } catch (_) {}
        errorKey = "agenda.storage"
        return []
    }

    function valid(value: string): bool {
        return /^(?:(?:https|webcal):\/\/[a-z0-9.-]+(?::\d+)?\/[^\s\\]+|%[A-Z_][A-Z0-9_]*%)$/i.test(value)
    }

    function cache(id: string): string {
        return Addon.Storage.file("Clock/feeds/" + id + ".ics")
    }

    function save(list: var): bool {
        const text = JSON.stringify(list)
        if (errorKey === "agenda.storage" || FileStore.read(path) !== original || !FileStore.write(path, text)) {
            errorKey = "agenda.storage"
            return false
        }
        sources = list
        original = text
        errorKey = ""
        return true
    }

    function add(name: string, address: string): bool {
        const url = address.trim().replace(/^webcal:/i, "https:")
        if (!name.trim() || !valid(url) || sources.length >= 8 || sources.some(c => c.url === url)) {
            errorKey = "agenda.invalid"
            return false
        }
        const id = String(Date.now())
        if (!save([...sources, { id, name: name.trim(), url, color: sources.length % 4, visible: true }]))
            return false
        refresh()
        return true
    }

    function change(id: string, remove: bool) {
        const list = remove ? sources.filter(c => c.id !== id)
            : sources.map(c => c.id === id ? Object.assign({}, c, { visible: !c.visible }) : c)
        if (!save(list))
            return
        if (pending === id)
            finish("", true)
        if (remove) {
            if (initialized)
                worker.sendMessage({ id, remove: true })
            delete results[id]
            delete checked[id]
            delete loaded[id]
            delete failures[id]
            if (FileStore.exists(cache(id)) && !FileStore.write(cache(id), ""))
                errorKey = "agenda.cache"
        }
        if (!remove && list.some(c => c.id === id && c.visible))
            open(new Date(from).getFullYear(), new Date(from).getMonth())
        else
            refresh()
    }

    // Singletons load on first use; this begins syncing before any popup opens.
    function start() {
        if (!from)
            open(new Date().getFullYear(), new Date().getMonth())
    }

    function open(year: int, month: int) {
        from = new Date(year, month, 1).getTime()
        to = new Date(year, month + 1, 1).getTime()
        revision++
        cacheQueue = sources.filter(c => c.visible).map(c => c.id)
        refresh()
    }

    function resetWorker() {
        const previous = worker
        worker = null
        initialized = false
        loaded = {}
        previous?.destroy()
    }

    function process(text: string) {
        job.text = text
        job.phase = "initialization"
        timeout.restart()
        try {
            if (!worker)
                worker = factory.createObject(feeds)
            if (!worker)
                finish("create")
            else if (initialized)
                dispatch()
        } catch (_) {
            finish("create")
        }
    }

    function dispatch() {
        if (job?.phase !== "initialization")
            return
        job.phase = "processing"
        try {
            const message = { id: job.id, token: job.token, from, to, revision, now: Date.now() }
            if (job.text)
                message.text = job.text
            worker.sendMessage(message)
        } catch (_) {
            finish("dispatch")
        }
    }

    function zoneOffsets(names: var): var {
        const offsets = {}
        for (const zone of names) {
            const date = zones.format(zone, "yyyy-MM-dd HH:mm", "C")
            const parts = /^(\d+)-(\d+)-(\d+) (\d+):(\d+)$/.exec(date)
            if (parts) {
                const there = Date.UTC(+parts[1], +parts[2] - 1, +parts[3], +parts[4], +parts[5])
                offsets[zone] = Math.round((there - Date.now()) / 900000) * 15
            }
        }
        return offsets
    }

    function receive(reply: var) {
        if (reply.initialized) {
            initialized = true
            dispatch()
            return
        }
        if (!job || job.phase !== "processing" || reply.token !== job.token || reply.id !== job.id)
            return
        if (reply.zones) {
            try {
                worker.sendMessage({ id: job.id, token: job.token, offsets: zoneOffsets(reply.zones) })
            } catch (_) {
                finish("timezone")
            }
            return
        }
        if (reply.reason) {
            finish(reply.reason)
            return
        }
        const id = job.id
        loaded[id] = true
        if (reply.revision === revision) {
            cacheQueue = cacheQueue.filter(key => key !== id)
            results = Object.assign({}, results, { [id]: reply })
        }
        if (job.fresh && !FileStore.write(cache(id), job.text)) {
            errorKey = "agenda.cache"
            console.warn("FelidDay iCal: cache/write")
        }
        finish("")
    }

    function refresh(force = false) {
        const now = Date.now()
        queue = sources.filter(c => c.visible && !(job?.fresh && c.id === pending)
            && (force || queue.includes(c.id) || (checked[c.id] ?? 0) <= now)).map(c => c.id)
        advance()
    }

    function advance() {
        if (job)
            return
        // Serialize cache reads, reindexing and downloads. A month change replaces
        // the queued views, never the active download or its timeout.
        while (cacheQueue.length || queue.length) {
            const fresh = !cacheQueue.length
            const id = fresh ? queue.shift() : cacheQueue.shift()
            const item = sources.find(c => c.id === id && c.visible)
            if (!item)
                continue
            const text = fresh || loaded[id] ? "" : FileStore.read(cache(id))
            if (!fresh && !loaded[id] && !text)
                continue
            job = { id, token: ++sequence, fresh, phase: fresh ? "download" : "cache" }
            if (fresh)
                fetchCalendar(item)
            else
                process(text)
            return
        }
    }

    function fetchCalendar(item: var) {
        const address = item.url.startsWith("%") ? Environment.value(item.url.slice(1, -1)) : item.url
        const url = (address || "").replace(/^webcal:/i, "https:")
        if (!valid(url) || !/^https:\/\//i.test(url)) {
            finish(address ? "invalid-address" : "missing-variable")
            return
        }
        const xhr = new XMLHttpRequest()
        request = xhr
        xhr.onreadystatechange = () => {
            if (xhr !== feeds.request || xhr.readyState !== XMLHttpRequest.DONE)
                return
            feeds.request = null
            xhr.onreadystatechange = null
            if (xhr.status < 200 || xhr.status >= 300) {
                feeds.finish(xhr.status ? "http-" + xhr.status : "network")
                return
            }
            const body = xhr.responseText
            if (!body)
                feeds.finish("empty")
            else if (body.length > 4194304)
                feeds.finish("size-limit")
            else
                feeds.process(body)
        }
        try {
            xhr.open("GET", url)
            timeout.restart()
            xhr.send()
        } catch (_) {
            finish("request")
        }
    }

    function finish(reason: string, cancelled = false) {
        const task = job
        if (!task)
            return
        timeout.stop()
        const xhr = request
        request = null
        job = null
        xhr?.abort()
        const id = task.id
        if (task.phase === "processing" && (cancelled || reason === "timeout" || reason === "timezone")) {
            // The worker may still finish. Discard its in-memory result in FIFO order.
            delete loaded[id]
            worker.sendMessage({ id, remove: true })
        }
        if (cancelled)
            return
        if (reason)
            console.warn("FelidDay iCal:", task.fresh ? "sync" : "cache", task.phase, reason)
        if (task.fresh || reason) {
            checked[id] = Date.now() + (reason ? 300000 : 1800000)
            failures = Object.assign({}, failures, { [id]: !!reason })
        }
        Qt.callLater(advance)
    }

    function events(key: string): var {
        const rows = []
        for (const item of sources) {
            if (!item.visible)
                continue
            for (const event of results[item.id]?.days[key] ?? [])
                rows.push({ event, name: item.name, color: item.color })
        }
        return rows.sort((a, b) => a.event.start - b.event.start)
    }

    function colorsFor(key: string): var {
        const colors = []
        for (const item of sources) {
            if (item.visible && results[item.id]?.days[key]?.length && !colors.includes(item.color)) {
                colors.push(item.color)
                if (colors.length === 2)
                    break
            }
        }
        return colors
    }
}
