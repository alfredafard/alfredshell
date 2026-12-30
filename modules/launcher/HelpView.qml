import QtQuick
import QtQuick.Layouts
import "../../"

Item {
    id: root

    property alias currentIndex: listView.currentIndex
    property alias count: listView.count
    signal actionSelected(string mode, string action)
    signal currentKeyChanged(string key)

    readonly property var menuItems: [
        {
            mode: "apps",
            title: "Applications",
            desc: "Search and launch desktop applications",
            icon: "\ue5c3",
            key: "app"
        },
        {
            mode: "wallpapers",
            title: "Wallpapers",
            desc: "Browse wallpapers, press Enter to apply with smooth animation",
            icon: "\ue3f4",
            key: "w"
        },
        {
            mode: "clipboard",
            title: "Clipboard History",
            desc: "Browse clipboard text and images, press Enter to copy",
            icon: "\ue14d",
            key: "c"
        },
        {
            mode: "emojis",
            title: "Emoji Picker",
            desc: "Search emojis and type them directly into active window",
            icon: "\ue24e",
            key: "e"
        },
        {
            mode: "screenshot_direct",
            title: "Screenshot (Select Region)",
            desc: "Select a screen area to save and copy to clipboard",
            icon: "\ue412",
            key: "s"
        },
        {
            mode: "screenshot_annotate",
            title: "Screenshot (Fullscreen)",
            desc: "Instantly capture entire screen without selecting",
            icon: "\ue3b4",
            key: "a"
        },
        {
            mode: "files",
            title: "File Search",
            desc: "Search files and folders in your home directory (! <query>)",
            icon: "\ue2c7",
            key: "!"
        },
        {
            mode: "web",
            title: "Web Search",
            desc: "Search Google in your default web browser (@ <query>)",
            icon: "\ue8b6",
            key: "@"
        },
        {
            mode: "calc",
            title: "Calculator",
            desc: "Evaluate math expressions and copy result (= <expr>)",
            icon: "\uea5f",
            key: "="
        }
    ]

    ListView {
        id: listView
        anchors.fill: parent
        clip: true
        spacing: 5
        model: root.menuItems
        currentIndex: 0

        onCurrentIndexChanged: {
            if (currentIndex >= 0 && currentIndex < root.menuItems.length) {
                listView.positionViewAtIndex(currentIndex, ListView.Contain)
                root.currentKeyChanged(root.menuItems[currentIndex].key)
            }
        }

        highlightFollowsCurrentItem: false
        highlight: Rectangle {
            width: listView.width
            height: 48
            radius: 12
            color: Theme.colMain
            z: 0

            y: listView.currentItem ? listView.currentItem.y : 0
            Behavior on y {
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }
        }

        delegate: Item {
            id: rowCard
            required property var modelData
            required property int index

            width: listView.width
            height: 48
            z: 1

            readonly property bool isCurrent: listView.currentIndex === index

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: rowMouse.containsMouse && !rowCard.isCurrent ? Qt.rgba(1, 1, 1, 0.05) : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Text {
                    text: modelData.icon
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSize + 4
                    color: rowCard.isCurrent ? Theme.colOnMain : Theme.colMain
                    scale: rowCard.isCurrent ? 1.08 : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        text: modelData.title
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize
                        font.weight: Font.Normal
                        color: rowCard.isCurrent ? Theme.colOnMain : Theme.colFg
                    }

                    Text {
                        text: modelData.desc
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 3
                        color: rowCard.isCurrent ? Theme.withOpacity(Theme.colOnMain, 0.7) : Theme.colMuted
                        elide: Text.ElideRight
                    }
                }

                Rectangle {
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                    Layout.preferredHeight: 24
                    Layout.preferredWidth: 46
                    radius: 12
                    color: rowCard.isCurrent ? Theme.withOpacity(Theme.colOnMain, 0.22) : Qt.rgba(1, 1, 1, 0.08)

                    Text {
                        anchors.centerIn: parent
                        text: modelData.key
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize - 2
                        color: rowCard.isCurrent ? Theme.colOnMain : Theme.colMuted
                    }
                }
            }

            MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    listView.currentIndex = index
                    root.actionSelected(modelData.mode, modelData.mode)
                }
            }
        }
    }

    function selectCurrent() {
        if (root.menuItems.length > 0 && listView.currentIndex >= 0 && listView.currentIndex < root.menuItems.length) {
            const item = root.menuItems[listView.currentIndex]
            if (item) root.actionSelected(item.mode, item.mode)
        }
    }

    function moveUp() {
        if (listView.currentIndex > 0) {
            listView.currentIndex--
            listView.positionViewAtIndex(listView.currentIndex, ListView.Contain)
        }
    }

    function moveDown() {
        if (listView.currentIndex < root.menuItems.length - 1) {
            listView.currentIndex++
        }
    }
}
