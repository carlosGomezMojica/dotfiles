pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Uso de IA (sesión de 5 h y semana) de Codex y Claude Code para la cápsula central. Los
// datos salen de scripts/ai-usage.py: límites oficiales y tokens de los registros locales.
Singleton {
    id: root

    readonly property string script: Quickshell.shellDir + "/scripts/ai-usage.py"

    // Lo mismo para cada herramienta (AiProvider): Ai.codex.sessionPercent, Ai.claude.weeklyReset…
    readonly property AiProvider codex: AiProvider { name: "CODEX"; tone: Theme.success }   // verde
    readonly property AiProvider claude: AiProvider { name: "CLAUDE"; tone: Theme.warning } // naranja
    readonly property var providers: [codex, claude]
    readonly property bool ready: codex.ready || claude.ready

    // Reloj para las cuentas atrás
    property date now: new Date()

    function parse(iso) { return iso ? new Date(iso) : null }

    function refresh(force) {
        if (usage.running) return
        usage.command = ["python3", script].concat(force ? ["--force"] : [])
        usage.running = true
    }

    // 1234567 -> "1.2M", 345678 -> "346K"
    function formatTokens(n) {
        if (n >= 1e9) return (n / 1e9).toFixed(1) + "B"
        if (n >= 1e6) return (n / 1e6).toFixed(1) + "M"
        if (n >= 1e3) return Math.round(n / 1e3) + "K"
        return String(Math.round(n))
    }

    // Tiempo hasta `date`: "2H 13M", o "3D 4H" si falta más de un día
    function until(date) {
        if (!date) return "—"
        const mins = Math.max(0, Math.round((date - now) / 60000))
        const d = Math.floor(mins / 1440), h = Math.floor(mins % 1440 / 60), m = mins % 60
        return d > 0 ? d + "D " + h + "H" : h > 0 ? h + "H " + m + "M" : m + "M"
    }

    // "lunes 27 oct, 09:00"
    function formatReset(date) {
        // Redondeado al minuto: la API da la hora con segundos sueltos (08:59:59.9 -> 09:00)
        return date ? new Date(Math.round(date / 60000) * 60000).toLocaleString(Qt.locale(), "dddd d MMM, HH:mm") : "—"
    }

    Process {
        id: usage
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(text)
                    root.codex.data = parsed.codex ?? null
                    root.claude.data = parsed.claude ?? null
                } catch (e) {}
            }
        }
    }

    // El script cachea los límites 15 min: refrescar cada 5 basta (y suma los tokens nuevos)
    Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refresh(false)
    }

    Timer {
        interval: 30 * 1000
        repeat: true
        running: true
        onTriggered: root.now = new Date()
    }
}
