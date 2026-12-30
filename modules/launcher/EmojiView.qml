import QtQuick
import QtQuick.Layouts
import "../../"
import "../../services"

Item {
    id: root

    property string filterText: ""
    property alias currentIndex: gridView.currentIndex
    property alias count: gridView.count
    signal itemSelected(string emoji)

    readonly property var filteredEmojis: EmojiService.search(filterText)

    onFilteredEmojisChanged: {
        currentIndex = 0
        gridView.positionViewAtBeginning()
    }

    readonly property int cols: Math.max(1, Math.floor(gridView.width / 46))
    readonly property real dynamicCellSize: gridView.width > 0 ? gridView.width / cols : 46

    GridView {
        id: gridView
        anchors.fill: parent
        clip: true
        cellWidth: root.dynamicCellSize
        cellHeight: root.dynamicCellSize
        model: root.filteredEmojis
        currentIndex: 0

        onCurrentIndexChanged: {
            if (currentIndex >= 0 && currentIndex < gridView.count) {
                gridView.positionViewAtIndex(currentIndex, GridView.Contain)
            }
        }

        add: Transition {
            NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "scale"; from: 0.85; to: 1; duration: 200; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            NumberAnimation { properties: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { properties: "scale"; to: 0.85; duration: 140; easing.type: Easing.InCubic }
        }

        displaced: Transition {
            NumberAnimation { properties: "x,y"; duration: 200; easing.type: Easing.OutCubic }
        }

        highlightFollowsCurrentItem: false
        highlight: Item {
            width: gridView.cellWidth
            height: gridView.cellHeight
            z: 0
            x: gridView.currentItem?.x ?? 0
            y: gridView.currentItem?.y ?? 0

            Behavior on x {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                NumberAnimation { duration: 130; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.centerIn: parent
                width: gridView.cellWidth - 4
                height: gridView.cellHeight - 4
                radius: 12
                color: Theme.colMain
            }
        }

        delegate: Item {
            id: emojiCard
            required property var modelData
            required property int index

            width: gridView.cellWidth
            height: gridView.cellHeight
            z: 1

            readonly property bool isCurrent: gridView.currentIndex === index

            Rectangle {
                anchors.centerIn: parent
                width: gridView.cellWidth - 4
                height: gridView.cellHeight - 4
                radius: 12
                color: emojiMouse.containsMouse && !emojiCard.isCurrent ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: modelData.e
                    font.pixelSize: 22
                    scale: emojiCard.isCurrent ? 1.1 : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    id: emojiMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        gridView.currentIndex = index
                        root.itemSelected(modelData.e)
                    }
                }
            }
        }
    }

    Item {
        anchors.centerIn: parent
        width: emptyCol.implicitWidth
        height: emptyCol.implicitHeight
        visible: root.filteredEmojis.length === 0

        ColumnLayout {
            spacing: 2
            id: emptyCol

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "\ue24e"
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 24
                color: Theme.colMuted
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "No emojis found"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: Theme.colMuted
            }
        }
    }

    function selectCurrent() {
        if (root.filteredEmojis.length > 0 && gridView.currentIndex >= 0 && gridView.currentIndex < root.filteredEmojis.length) {
            const item = root.filteredEmojis[gridView.currentIndex]
            if (item) root.itemSelected(item.e)
        }
    }

    function moveLeft() {
        if (gridView.currentIndex > 0) {
            gridView.currentIndex--
            gridView.positionViewAtIndex(gridView.currentIndex, GridView.Contain)
        }
    }

    function moveRight() {
        if (gridView.currentIndex < gridView.count - 1) {
            gridView.currentIndex++
            gridView.positionViewAtIndex(gridView.currentIndex, GridView.Contain)
        }
    }

    function moveUp() {
        if (gridView.currentIndex >= root.cols) {
            gridView.currentIndex -= root.cols
            gridView.positionViewAtIndex(gridView.currentIndex, GridView.Contain)
        }
    }

    function moveDown() {
        if (gridView.currentIndex + root.cols < gridView.count) {
            gridView.currentIndex += root.cols
            gridView.positionViewAtIndex(gridView.currentIndex, GridView.Contain)
        }
    }
}
