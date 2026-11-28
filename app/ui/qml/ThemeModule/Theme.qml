pragma Singleton
import QtQuick

QtObject {
    // Color palette — dark theme (Catppuccin Mocha inspired)
    readonly property color background: "#1e1e2e"
    readonly property color surface: "#313244"
    readonly property color surfaceHover: "#45475a"
    readonly property color surfaceActive: "#585b70"
    readonly property color border: "#45475a"
    readonly property color textPrimary: "#cdd6f4"
    readonly property color textSecondary: "#a6adc8"
    readonly property color textMuted: "#6c7086"
    readonly property color accent: "#89b4fa"
    readonly property color accentHover: "#b4befe"
    readonly property color success: "#a6e3a1"
    readonly property color warning: "#f9e2af"
    readonly property color error: "#f38ba8"
    readonly property color info: "#89dceb"

    // Typography
    readonly property string fontFamily: "Segoe UI"
    readonly property int fontSizeSmall: 12
    readonly property int fontSizeNormal: 14
    readonly property int fontSizeLarge: 16
    readonly property int fontSizeTitle: 20
    readonly property int fontSizeHeader: 24

    // Geometry
    readonly property int radiusSmall: 6
    readonly property int radiusMedium: 10
    readonly property int radiusLarge: 14
    readonly property int spacingSmall: 8
    readonly property int spacingMedium: 12
    readonly property int spacingLarge: 20
    readonly property int sideMenuWidth: 220
    readonly property int headerHeight: 48
}
