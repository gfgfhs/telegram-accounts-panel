pragma Singleton
import QtQuick

QtObject {
    // ---- Палитра (тёмная тема, акцент - голубой в стиле Telegram) ----
    readonly property color background: "#0e1015"
    readonly property color sidebar: "#12151c"
    readonly property color surface: "#161a22"
    readonly property color surfaceHover: "#1d222d"
    readonly property color surfaceActive: "#24304a"
    readonly property color border: "#262c3a"
    readonly property color textPrimary: "#e8ebf2"
    readonly property color textSecondary: "#a4adbf"
    readonly property color textMuted: "#6c7589"
    readonly property color accent: "#3aa0f5"
    readonly property color accentHover: "#63b6f8"
    // ВАЖНО: имя не может начинаться с "on" + заглавная буква (QML считает такое обработчиком сигнала)
    readonly property color textOnAccent: "#07131f"
    readonly property color success: "#4cd48a"
    readonly property color warning: "#f2b84b"
    readonly property color error: "#f06a6a"
    readonly property color info: "#5ac8e8"

    // ---- Типографика ----
    readonly property string fontFamily: "Segoe UI"
    readonly property string iconFont: "Segoe MDL2 Assets"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeTitle: 20
    readonly property int fontSizeHeader: 26

    // ---- Геометрия ----
    readonly property int radiusSmall: 6
    readonly property int radiusMedium: 10
    readonly property int radiusLarge: 14
    readonly property int spacingSmall: 8
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 20
    readonly property int sideMenuWidth: 240
    readonly property int headerHeight: 48

    // ---- Анимации ----
    readonly property int animFast: 120
    readonly property int animNormal: 220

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
