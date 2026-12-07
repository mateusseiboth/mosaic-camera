import QtQuick
import Mosaic.Controls

// Round outlined button of the camera's side column (WP app bar style).
Tilt {
    id: btn
    property string icon
    property real diameter: 46
    property bool active: false
    width: diameter + 16
    height: diameter + 16
    opacity: enabled ? 1 : 0.4

    Rectangle {
        anchors.centerIn: parent
        width: btn.diameter
        height: btn.diameter
        radius: width / 2
        color: btn.pressed || btn.active ? Theme.foreground : "#59000000"
        border.color: Theme.foreground
        border.width: 2
        Icon {
            anchors.centerIn: parent
            name: btn.icon
            size: btn.diameter * 0.48
            color: btn.pressed || btn.active ? "#000000" : "#ffffff"
        }
    }
}
