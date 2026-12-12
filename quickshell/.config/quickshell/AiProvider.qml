import QtQuick

// Uso de una herramienta de IA (Ai.codex, Ai.claude): `data` es su parte del JSON de
// scripts/ai-usage.py, que rellena el singleton Ai
QtObject {
    required property string name     // "CODEX", "CLAUDE"
    required property color tone
    property var data: null

    readonly property bool ready: data !== null
    readonly property string plan: data?.plan ?? ""
    readonly property real sessionPercent: Math.max(0, data?.session?.percent ?? 0)
    readonly property real weeklyPercent: Math.max(0, data?.weekly?.percent ?? 0)
    readonly property bool hasLimits: (data?.session?.percent ?? -1) >= 0
    readonly property var sessionReset: parse(data?.session?.resetsAt)
    readonly property var weeklyReset: parse(data?.weekly?.resetsAt)
    readonly property real sessionTokens: data?.session?.tokens ?? 0
    readonly property real weeklyTokens: data?.weekly?.tokens ?? 0
    readonly property real todayTokens: data?.today ?? 0
    readonly property bool live: data?.live ?? false
    readonly property var fetchedAt: parse(data?.fetchedAt)
    readonly property string error: data?.error ?? ""

    function parse(iso) { return iso ? new Date(iso) : null }
}
