pragma Singleton
import QtQuick

QtObject {
    // ---- Палитра: глубокий тёмный фон + Telegram-акцент ----
    readonly property color background: "#0b0d12"
    readonly property color sidebar: "#0f1218"
    readonly property color surface: "#141820"
    readonly property color surfaceHover: "#1a1f2a"
    readonly property color surfaceActive: "#222938"
    readonly property color border: "#252b38"
    readonly property color borderSubtle: "#1c212c"

    readonly property color textPrimary: "#eef1f7"
    readonly property color textSecondary: "#9aa3b5"
    readonly property color textMuted: "#6b7385"

    readonly property color accent: "#2a9ef5"
    readonly property color accentHover: "#4db0f8"
    readonly property color accentSoft: "#1a3a55"
    // ВАЖНО: имя не может начинаться с "on" + заглавная (QML считает это обработчиком)
    readonly property color textOnAccent: "#061018"

    readonly property color success: "#3ecf8e"
    readonly property color warning: "#f0b429"
    readonly property color error: "#ef6b6b"
    readonly property color info: "#4fc3e8"

    // ---- Типографика ----
    readonly property string fontFamily: "Segoe UI"
    readonly property string iconFont: "Segoe MDL2 Assets"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeTitle: 20
    readonly property int fontSizeHeader: 24

    // ---- Геометрия ----
    readonly property int radiusSmall: 8
    readonly property int radiusMedium: 12
    readonly property int radiusLarge: 16
    readonly property int spacingSmall: 8
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 20
    readonly property int sideMenuWidth: 248
    readonly property int headerHeight: 48

    // ---- Анимации ----
    readonly property int animFast: 100
    readonly property int animNormal: 200

    // ---- Статусы аккаунтов ----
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

    // ---- Статусы задач ----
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
