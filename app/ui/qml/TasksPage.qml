import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    function rowFrom(t) {
        return {
            taskId: t.id,
            name: t.name,
            status: t.status,
            progress: t.progress,
            total: t.total,
            done: t.done,
            message: t.message || "",
            error: t.error || ""
        }
    }

    function indexOfTask(id) {
        for (var i = 0; i < tasksModel.count; i++) {
            if (tasksModel.get(i).taskId === id)
                return i
        }
        return -1
    }

    function clearFinished() {
        for (var i = tasksModel.count - 1; i >= 0; i--) {
            var s = tasksModel.get(i).status
            if (s === "completed" || s === "failed" || s === "cancelled")
                tasksModel.remove(i)
        }
    }

    ListModel { id: tasksModel }

    Component.onCompleted: {
        var all = taskManager.list_tasks()
        for (var i = 0; i < all.length; i++)
            tasksModel.insert(0, rowFrom(all[i]))
    }

    Connections {
        target: taskManager
        function onTaskAdded(taskId) {
            var t = taskManager.get_task(taskId)
            if (t) tasksModel.insert(0, root.rowFrom(t))
        }
        function onTaskUpdated(taskId) {
            var t = taskManager.get_task(taskId)
            var i = root.indexOfTask(taskId)
            if (t && i >= 0) tasksModel.set(i, root.rowFrom(t))
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Задачи"
            subtitle: "Фоновые операции: импорт, конвертация, проверки, рассылка"
            AppButton {
                text: "Очистить завершённые"
                buttonType: "secondary"
                onClicked: root.clearFinished()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: tasksList
                anchors.fill: parent
                clip: true
                spacing: 10
                model: tasksModel
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animNormal }
                }
                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }

                delegate: Rectangle {
                    id: card
                    required property string taskId
                    required property string name
                    required property string status
                    required property int progress
                    required property int total
                    required property int done
                    required property string message
                    required property string error

                    readonly property bool active: status === "running" || status === "pending" || status === "paused"

                    width: tasksList.width
                    height: body.implicitHeight + 28
                    radius: Theme.radiusLarge
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: body
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 16
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Text {
                                Layout.fillWidth: true
                                text: card.name
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLarge
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Badge {
                                text: Theme.taskLabel(card.status)
                                badgeType: Theme.taskBadgeType(card.status)
                            }
                            AppButton {
                                visible: card.active
                                text: "Отмена"
                                buttonType: "danger"
                                onClicked: appController.cancel_task(card.taskId)
                            }
                        }

                        AppProgress {
                            Layout.fillWidth: true
                            value: card.progress
                            indeterminate: card.status === "running" && card.total === 0
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                Layout.fillWidth: true
                                text: card.message
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall + 1
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: card.total > 0
                                text: card.done + " / " + card.total + "  ·  " + card.progress + "%"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall + 1
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: card.error !== ""
                            text: card.error
                            color: Theme.error
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall + 1
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: tasksModel.count === 0
                glyph: "\uE8FD"
                title: "Задач пока нет"
                subtitle: "Здесь появятся импорт, проверки, конвертация и рассылки"
            }
        }
    }
}
