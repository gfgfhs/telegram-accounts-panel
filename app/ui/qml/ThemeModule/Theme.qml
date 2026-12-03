pragma Singleton
import QtQuick

QtObject {
    // Палитра ближе к упрощённому макету
    readonly property color background: "#0b111b"
    readonly property color sidebar: "#121a28"
    readonly property color surface: "#121a28"
    readonly property color surfaceHover: "#182235"
    readonly property color surfaceActive: "#1e2a3d"
    readonly property color border: "#243049"
    readonly property color borderSubtle: "#1a2438"

    readonly property color textPrimary: "#e6ebf5"
    readonly property color textSecondary: "#8795b0"
    readonly property color textMuted: "#8795b0"

    readonly property color accent: "#2aa3f0"
    readonly property color accentHover: "#4db3f5"
    readonly property color accentSoft: "#10304a"
    readonly property color textOnAccent: "#04121f"

    readonly property color success: "#35c98a"
    readonly property color warning: "#e6b83a"
    readonly property color error: "#ef5b6b"
    readonly property color info: "#2aa3f0"
    readonly property color frozen: "#a07df0"

    readonly property string fontFamily: "Segoe UI"
    readonly property string iconFont: "Segoe MDL2 Assets"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeTitle: 20
    readonly property int fontSizeHeader: 24

    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 10
    readonly property int radiusLarge: 12
    readonly property int spacingSmall: 8
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 20
    readonly property int sideMenuWidth: 170
    readonly property int headerHeight: 48

    readonly property int animFast: 100
    readonly property int animNormal: 200

    function statusLabel(s) {
        switch (s) {
        case "active": return "Активен"
        case "spamblock": return "Спамблок"
        case "dead": return "Слетел"
        case "frozen": return "Заморожен"
        case "banned": return "Забанен"
        case "need_2fa": return "Нужен 2FA"
        case "error": return "Ошибка проверки"
        default: return "Не проверялся"
        }
    }

    function statusColor(s) {
        switch (s) {
        case "active": return success
        case "spamblock": return warning
        case "dead":
        case "banned": return error
        case "frozen": return frozen
        case "need_2fa": return accent
        case "error": return warning
        default: return textMuted
        }
    }

    function statusBadgeType(s) {
        switch (s) {
        case "active": return "active"
        case "spamblock": return "spam"
        case "dead":
        case "frozen":
        case "banned": return "dead"
        case "need_2fa": return "info"
        case "error": return "warning"
        default: return "default"
        }
    }

    function taskLabel(s) {
        switch (s) {
        case "pending": return "В очереди"
        case "running": return "Выполняется"
        case "paused": return "Пауза"
        case "completed": return "Готово"
        case "failed": return "Ошибка"
        case "cancelled": return "Отменено"
        default: return s
        }
    }

    function taskBadgeType(s) {
        switch (s) {
        case "running": return "info"
        case "completed": return "success"
        case "failed": return "error"
        case "paused": return "warning"
        default: return "default"
        }
    }
}
