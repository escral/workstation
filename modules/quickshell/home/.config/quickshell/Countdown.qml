pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// One countdown from a start time, e.g. the end of a work day. Kept on disk,
// so a Quickshell restart or a reboot doesn't lose it.
Singleton {
    id: root

    readonly property real start: state.start
    readonly property real end: state.end
    readonly property real now: clock.date.getTime()

    readonly property bool running: end > 0 && now < end
    // The panel is one for all screens, opened from the bar and the launcher.
    property bool editing: false
    readonly property bool expired: end > 0 && now >= end

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    FileView {
        id: store
        path: Quickshell.statePath("timer.json")
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }

        JsonAdapter {
            id: state
            property real start: 0
            property real end: 0
        }
    }

    function set(startMs, minutes) {
        state.start = startMs;
        state.end = startMs + minutes * 60000;
        store.writeAdapter();
    }

    function clear() {
        state.start = 0;
        state.end = 0;
        store.writeAdapter();
    }

    function pad(n) {
        return String(n).padStart(2, "0");
    }

    function clockText(ms) {
        const d = new Date(ms);
        return pad(d.getHours()) + ":" + pad(d.getMinutes());
    }

    function hm(minutes) {
        return Math.floor(minutes / 60) + ":" + pad(minutes % 60);
    }

    function durationText(minutes) {
        const h = Math.floor(minutes / 60), m = minutes % 60;
        return [h ? h + " h" : "", m ? m + " min" : ""].filter(s => s).join(" ");
    }

    // Typed fast, so any separator or none: "8 30", "8:30", "8.30", "830"
    // and "8" are all 08:30 or 08:00 today.
    function parseStart(text) {
        const m = text.trim().match(/^(\d{1,2})(?:[\s:.,]+(\d{1,2})|(\d{2}))?$/);
        if (!m)
            return null;
        const h = Number(m[1]), min = Number(m[2] ?? m[3] ?? 0);
        if (h > 23 || min > 59)
            return null;
        const d = new Date(now);
        d.setHours(h, min, 0, 0);
        return d.getTime();
    }

    // In minutes. A bare number is minutes ("5", "90"); "8 30" and "8:30"
    // are hours and minutes; "2h", "1h30", "45m" say which. The panel shows
    // how it was read before it starts.
    function parseDuration(text) {
        const t = text.trim().toLowerCase();
        let m, minutes = null;
        if ((m = t.match(/^(\d+)\s*[mм][a-zа-я]*$/)))
            minutes = Number(m[1]);
        else if ((m = t.match(/^(\d+)\s*[hч][a-zа-я]*\s*(?:(\d{1,2})\s*[mм]?[a-zа-я]*)?$/)))
            minutes = Number(m[1]) * 60 + Number(m[2] ?? 0);
        else if ((m = t.match(/^(\d+)$/)))
            minutes = Number(m[1]);
        else if ((m = t.match(/^(\d{1,2})[\s:.,]+(\d{1,2})$/)))
            minutes = Number(m[2]) < 60 ? Number(m[1]) * 60 + Number(m[2]) : null;
        return minutes > 0 && minutes <= 24 * 60 ? minutes : null;
    }
}
