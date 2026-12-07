import QtQuick
import Mosaic.Controls

// Camera settings, sliding in from the right like the phone's camera
// "configurações": self-timer, grid, aspect ratio.
Rectangle {
    id: flyout

    property bool open: false
    property int timer: 0          // seconds, 0 = off
    property bool grid: false
    property string aspect: "16:9"

    color: Theme.background
    visible: x < parent.width
    x: open ? 0 : parent.width
    Behavior on x { NumberAnimation { duration: Theme.durationNormal; easing.type: Easing.OutCubic } }

    MouseArea { anchors.fill: parent }

    Label { id: title; x: Theme.pageMargin; y: Theme.margin * 2; text: "Câmera"; textStyle: "title" }
    Label { id: header; x: Theme.pageMargin - 2; anchors.top: title.bottom; anchors.topMargin: -4; text: "configurações"; textStyle: "huge" }

    Flickable {
        anchors { top: header.bottom; topMargin: Theme.margin; left: parent.left; right: parent.right; bottom: parent.bottom }
        contentHeight: col.height + Theme.pageMargin
        clip: true
        Column {
            id: col
            x: Theme.pageMargin
            width: parent.width - Theme.pageMargin * 2
            spacing: Theme.margin * 1.4

            Label { text: "Temporizador"; textStyle: "subtle" }
            QtObject { id: timerGroup; property int value: flyout.timer; onValueChanged: flyout.timer = value }
            RadioButton { text: "Desligado"; group: timerGroup; value: 0 }
            RadioButton { text: "2 segundos"; group: timerGroup; value: 2 }
            RadioButton { text: "5 segundos"; group: timerGroup; value: 5 }
            RadioButton { text: "10 segundos"; group: timerGroup; value: 10 }

            ToggleSwitch {
                width: parent.width
                header: "Linhas de grade"
                autoToggle: false
                checked: flyout.grid
                onToggled: flyout.grid = !flyout.grid
            }

            Label { text: "Proporção da foto"; textStyle: "subtle" }
            QtObject { id: aspectGroup; property int value: flyout.aspect === "4:3" ? 1 : 0; onValueChanged: flyout.aspect = value === 1 ? "4:3" : "16:9" }
            RadioButton { text: "16:9"; group: aspectGroup; value: 0 }
            RadioButton { text: "4:3"; group: aspectGroup; value: 1 }
        }
    }

    Keys.onBackPressed: open = false
    Keys.onEscapePressed: open = false
}
