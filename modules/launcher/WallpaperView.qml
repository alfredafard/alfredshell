import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../../"
import "../../services"

Item {
    id: root

    property alias currentIndex: listView.currentIndex
    property alias count: listView.count
    property string filterText: ""
    signal itemSelected(string path)

    ScriptModel {
        id: filteredModel
        values: {
            const q = root.filterText.trim().toLowerCase()
            const all = WallpaperService.wallpapers || []
            if (q === "") return all
            return all.filter(w => (w.name || "").toLowerCase().includes(q))
        }
        onValuesChanged: {
            listView.currentIndex = 0
        }
    }

    readonly property alias filteredWallpapers: filteredModel.values

    function syncToCurrentWallpaper() {
        if (!WallpaperService.currentWallpaper || root.filteredWallpapers.length === 0) return
        const idx = root.filteredWallpapers.findIndex(w => w.path === WallpaperService.currentWallpaper)
        if (idx >= 0) {
            listView.currentIndex = idx
            Qt.callLater(function() {
                listView.positionViewAtIndex(idx, ListView.Center)
            })
        }
    }

    Connections {
        target: WallpaperService
        function onCurrentWallpaperChanged() {
            root.syncToCurrentWallpaper()
        }
        function onWallpapersChanged() {
            root.syncToCurrentWallpaper()
        }
    }

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(syncToCurrentWallpaper)
        }
    }

    WheelHandler {
        id: wheelHandler
        target: listView
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: (event) => {
            if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                root.moveRight()
            } else if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                root.moveLeft()
            }
        }
    }

    Item {
        id: cardMask
        width: 330
        height: 196
        visible: false
        layer.enabled: true
        layer.smooth: true

        Rectangle {
            anchors.fill: parent
            radius: 16
            color: "white"
        }
    }

    ListView {
        id: listView
        anchors.fill: parent
        orientation: ListView.Horizontal
        spacing: -5
        clip: true
        model: filteredModel
        currentIndex: 0

        readonly property real cardW: 330
        readonly property real cardH: 196
        readonly property real centerOffset: Math.max(0, (width - cardW) / 2)

        preferredHighlightBegin: centerOffset
        preferredHighlightEnd: centerOffset + cardW
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlightMoveDuration: 280

        add: Transition {
            NumberAnimation { properties: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { properties: "scale"; from: 0.88; to: 1; duration: 200; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            NumberAnimation { properties: "opacity"; to: 0; duration: 140; easing.type: Easing.InCubic }
            NumberAnimation { properties: "scale"; to: 0.88; duration: 140; easing.type: Easing.InCubic }
        }

        displaced: Transition {
            NumberAnimation { properties: "x"; duration: 200; easing.type: Easing.OutCubic }
        }

        delegate: Item {
            id: delegateRoot
            required property var modelData
            required property int index

            width: listView.cardW
            height: listView.height
            z: isCurrent ? 2 : 1

            readonly property bool isCurrent: listView.currentIndex === index

            Rectangle {
                id: cardBox
                anchors.centerIn: parent
                width: listView.cardW
                height: listView.cardH
                radius: 16
                color: Theme.colBg

                scale: delegateRoot.isCurrent ? 1.0 : (cardMouse.containsMouse ? 0.95 : 0.90)
                opacity: delegateRoot.isCurrent ? 1.0 : (cardMouse.containsMouse ? 0.85 : 0.60)

                Behavior on scale { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                border.color: delegateRoot.isCurrent ? Theme.colMain : (cardMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.25) : Qt.rgba(1, 1, 1, 0.08))
                border.width: delegateRoot.isCurrent ? 2 : 0
                Behavior on border.color { ColorAnimation { duration: 200 } }
                Behavior on border.width { NumberAnimation { duration: 200 } }

                Item {
                    anchors.fill: parent
                    anchors.margins: 2

                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: cardMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    Image {
                        anchors.fill: parent
                        source: modelData.fileUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 480
                        sourceSize.height: 280
                        cache: true
                    }
                }

                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        listView.currentIndex = index
                        root.applyCurrent()
                    }
                }
            }
        }
    }

    Item {
        anchors.centerIn: parent
        width: emptyCol.implicitWidth
        height: emptyCol.implicitHeight
        visible: root.filteredWallpapers.length === 0

        ColumnLayout {
            spacing: 2
            id: emptyCol

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "\ue1bc"
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSize + 24
                color: Theme.colMuted
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "No Wallpapers Found"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                color: Theme.colMuted
            }
        }
    }

    function applyCurrent() {
        if (root.filteredWallpapers.length > 0 && listView.currentIndex >= 0 && listView.currentIndex < root.filteredWallpapers.length) {
            const item = root.filteredWallpapers[listView.currentIndex]
            if (item && item.path) {
                WallpaperService.setWallpaper(item.path)
            }
        }
    }

    function selectCurrent() {
        applyCurrent()
    }

    function moveLeft() {
        if (listView.currentIndex > 0) listView.currentIndex--
    }

    function moveRight() {
        if (listView.currentIndex < root.filteredWallpapers.length - 1) listView.currentIndex++
    }
}
