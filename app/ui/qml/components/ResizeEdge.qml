import QtQuick
import QtQuick.Window

// Невидимая полоса по краю безрамочного окна для изменения размера.
Item {
    id: root
    property var window
    property int edges: 0

    visible: window !== null && window !== undefined && window.visibility !== Window.Maximized

    function cursorFor(e) {
        var h = (e & (Qt.LeftEdge | Qt.RightEdge)) !== 0
        var v = (e & (Qt.TopEdge | Qt.BottomEdge)) !== 0
        if (h && v) {
            var main = ((e & Qt.LeftEdge) && (e & Qt.TopEdge)) || ((e & Qt.RightEdge) && (e & Qt.BottomEdge))
            return main ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
        }
        return h ? Qt.SizeHorCursor : Qt.SizeVerCursor
    }

    HoverHandler { cursorShape: root.cursorFor(root.edges) }
    DragHandler {
        target: null
        onActiveChanged: if (active && root.window) root.window.startSystemResize(root.edges)
    }
}
