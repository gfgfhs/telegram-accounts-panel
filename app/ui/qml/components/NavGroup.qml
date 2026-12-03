import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

// Пункт бокового меню: либо одна страница (directPage), либо раскрывающийся список
// вложенных страниц (subItems: [{ title, page }]).
ColumnLayout {
    id: root
    property string title: ""
    property string glyph: ""
    property var subItems: []
    property int directPage: -1
    property int currentPage: 0
    property bool expanded: false
    property int badgeCount: 0
    signal pageRequested(int page)

    readonly property bool hasItems: subItems.length > 0
    readonly property bool active: {
        if (directPage >= 0) return currentPage === directPage
        for (var i = 0; i < subItems.length; i++) {
            if (subItems[i].page === currentPage) return true
        }
        return false
    }
    // Фиксированная высота подпунктов — без бага «implicitHeight = 0 при clip»
    readonly property int subHeight: hasItems ? subItems.length * 36 + (subItems.length - 1) * 2 : 0

    Layout.fillWidth: true
    spacing: 2

    // Если перешли на страницу группы извне — всегда раскрываем
    onActiveChanged: {
        if (active && hasItems)
            expanded = true
    }

    NavItem {
        title: root.title
        glyph: root.glyph
        active: root.directPage >= 0 && root.active
        subtle: root.hasItems && root.active
        chevron: root.hasItems
        open: root.expanded
        badgeCount: root.badgeCount
        onClicked: {
            if (root.hasItems) {
                // Если уже открыто и активны — только переключаем expand.
                // Если закрыто — открываем и при необходимости уходим на первую страницу.
                if (!root.expanded) {
                    root.expanded = true
                    if (!root.active)
                        root.pageRequested(root.subItems[0].page)
                } else if (root.active) {
                    root.expanded = false
                } else {
                    root.pageRequested(root.subItems[0].page)
                }
            } else {
                root.pageRequested(root.directPage)
            }
        }
    }

    Item {
        id: box
        Layout.fillWidth: true
        Layout.preferredHeight: (root.expanded && root.hasItems) ? root.subHeight : 0
        clip: true
        Behavior on Layout.preferredHeight {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        Column {
            id: col
            width: parent.width
            spacing: 2

            Repeater {
                model: root.subItems
                delegate: Rectangle {
                    id: sub
                    required property var modelData
                    readonly property bool current: root.currentPage === modelData.page

                    width: col.width
                    height: 36
                    radius: 8
                    color: current ? Theme.surfaceActive : (ma.containsMouse ? Theme.surfaceHover : "transparent")
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }

                    Row {
                        x: 48
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 10
                        Rectangle {
                            width: 6
                            height: 6
                            radius: 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: sub.current ? Theme.accent : Theme.textMuted
                        }
                        Text {
                            text: sub.modelData.title
                            color: sub.current ? Theme.textPrimary : Theme.textSecondary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeNormal
                            font.bold: sub.current
                        }
                    }

                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.pageRequested(sub.modelData.page)
                    }
                }
            }
        }
    }
}
