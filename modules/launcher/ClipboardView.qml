import QtQuick
import QtQuick.Layouts
import "../../"
import "../../services"

Item {
    id: root

    property string filterText: ""
    property alias currentIndex: listView.currentIndex
    property alias count: listView.count
    signal itemSelected(string id)

    readonly property var filteredItems: {
        const q = filterText.trim().toLowerCase()
        if (q === "") return ClipboardService.items
        return ClipboardService.items.filter(item => {
            return item.text.toLowerCase().includes(q)
        })
    }

    onFilteredItemsChanged: {
        currentIndex = 0
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 6

        // Top bar with small Clear All button on the right
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 26
            visible: Boolean(ConfigService.get("cliphistShowClearButton", true)) && root.filteredItems.length > 0

            Item { Layout.fillWidth: true } // spacer pushes to right

            Rectangle {
                id: clearBtn
                Layout.preferredHeight: 24
                Layout.preferredWidth: clearRow.implicitWidth + 14
                radius: 8
                color: clearMouse.containsMouse ? Qt.rgba(1, 0, 0, 0.18) : Qt.rgba(1, 1, 1, 0.06)
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: "\ue872"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize - 2
                        color: clearMouse.containsMouse ? "#ff6b6b" : Theme.colMuted
                    }

                    Text {
                        text: "Clear all"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        color: clearMouse.containsMouse ? "#ff6b6b" : Theme.colMuted
                    }
                }

                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ClipboardService.clearAll()
                }
            }
        }

        // Clipboard list
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: listView
                anchors.fill: parent
                clip: true
                spacing: 6
                model: root.filteredItems
                currentIndex: 0

                onCurrentIndexChanged: {
                    if (currentIndex >= 0 && currentIndex < root.filteredItems.length) {
                        positionViewAtIndex(currentIndex, ListView.Contain)
                    }
                }

                // Smooth transitions for search filtering
                add: Transition {
                    NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
                    NumberAnimation { properties: "scale"; from: 0.9; to: 1; duration: 200; easing.type: Easing.OutCubic }
                }

                remove: Transition {
                    NumberAnimation { properties: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
                    NumberAnimation { properties: "scale"; to: 0.9; duration: 140; easing.type: Easing.InCubic }
                }

                displaced: Transition {
                    NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
                }

                // Smooth sliding highlight rectangle
                highlightFollowsCurrentItem: false
                highlight: Rectangle {
                    width: listView.width
                    height: listView.currentItem ? listView.currentItem.height : 48
                    radius: 12
                    color: Theme.colMain
                    z: 0

                    y: listView.currentItem ? listView.currentItem.y : 0
                    Behavior on y {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                    Behavior on height {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }

                delegate: Item {
                    id: delegateItem
                    required property var modelData
                    required property int index

                    width: listView.width
                    height: (modelData.isImage && Boolean(ConfigService.get("cliphistShowImages", true))) ? 90 : 46
                    z: 1

                    readonly property bool isCurrent: listView.currentIndex === index

                    Rectangle {
                        anchors.fill: parent
                        radius: 12
                        color: itemMouse.containsMouse && !delegateItem.isCurrent ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 12

                        // Image thumbnail only when it is an image and previews are enabled
                        Item {
                            visible: modelData.isImage && Boolean(ConfigService.get("cliphistShowImages", true))
                            Layout.preferredWidth: 100
                            Layout.preferredHeight: 70
                            Layout.alignment: Qt.AlignVCenter

                            Rectangle {
                                anchors.fill: parent
                                radius: 8
                                color: Qt.rgba(0, 0, 0, 0.2)
                                clip: true

                                Image {
                                    anchors.fill: parent
                                    source: modelData.isImage && modelData.imagePath ? "file://" + modelData.imagePath : ""
                                    fillMode: Image.PreserveAspectFit
                                    sourceSize: Qt.size(200, 140)
                                    asynchronous: true
                                    cache: true
                                }
                            }
                        }

                        // Clean text preview (no icon)
                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: modelData.isImage ? "Image" : modelData.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize
                            font.weight: modelData.isImage ? Font.DemiBold : Font.Normal
                            color: delegateItem.isCurrent ? Theme.colOnMain : Theme.colFg
                            elide: Text.ElideRight
                            maximumLineCount: modelData.isImage ? 1 : Math.max(1, Math.min(4, Number(ConfigService.get("cliphistMaxTextLines", 2))))
                            wrapMode: Text.WrapAnywhere
                        }

                        // Per-item delete button
                        Rectangle {
                            id: delItemBtn
                            Layout.preferredWidth: 26
                            Layout.preferredHeight: 26
                            Layout.alignment: Qt.AlignVCenter
                            radius: 8
                            z: 2
                            visible: Boolean(ConfigService.get("cliphistShowDeleteButton", true)) && (itemMouse.containsMouse || delItemMouse.containsMouse || delegateItem.isCurrent)
                            color: delItemMouse.containsMouse
                                 ? (delegateItem.isCurrent ? Theme.withOpacity(Theme.colOnMain, 0.22) : Qt.rgba(1, 0, 0, 0.18))
                                 : (delegateItem.isCurrent ? Theme.withOpacity(Theme.colOnMain, 0.10) : Qt.rgba(1, 1, 1, 0.06))
                            Behavior on color { ColorAnimation { duration: 120 } }

                            Text {
                                anchors.centerIn: parent
                                text: "\ue5cd"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSize - 1
                                color: delItemMouse.containsMouse
                                     ? (delegateItem.isCurrent ? Theme.colOnMain : "#ff6b6b")
                                     : (delegateItem.isCurrent ? Theme.colOnMain : Theme.colMuted)
                            }

                            MouseArea {
                                id: delItemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ClipboardService.deleteItem(modelData.id)
                            }
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton
                        onClicked: {
                            listView.currentIndex = index
                            root.itemSelected(modelData.id)
                        }
                    }
                }
            }

            Item {
                anchors.centerIn: parent
                visible: root.filteredItems.length === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "\ue14d"
                        font.family: Theme.iconFontFamily
                        font.pixelSize: Theme.fontSize + 24
                        color: Theme.colMuted
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Clipboard is empty"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 2
                        color: Theme.colMuted
                    }
                }
            }
        }
    }

    function selectCurrent() {
        if (root.filteredItems.length > 0 && listView.currentIndex >= 0 && listView.currentIndex < root.filteredItems.length) {
            const item = root.filteredItems[listView.currentIndex]
            if (item) root.itemSelected(item.id)
        }
    }

    function moveUp() {
        if (listView.currentIndex > 0) {
            listView.currentIndex--
            listView.positionViewAtIndex(listView.currentIndex, ListView.Contain)
        }
    }

    function moveDown() {
        if (listView.currentIndex < root.filteredItems.length - 1) {
            listView.currentIndex++
            listView.positionViewAtIndex(listView.currentIndex, ListView.Contain)
        }
    }
}
