import QtQuick

// Stand-in for the camera (MOSAIC_CAMERA_DEMO=1): a generated landscape,
// gently moving so it reads as a live viewfinder.
Item {
    id: scene
    clip: true

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#4a7fb5" }
            GradientStop { position: 0.55; color: "#a9c9e4" }
            GradientStop { position: 0.56; color: "#5f7d4e" }
            GradientStop { position: 1.0; color: "#2f4a27" }
        }
    }
    // Sun
    Rectangle {
        width: scene.width * 0.22; height: width; radius: width / 2
        x: scene.width * 0.62 + drift.value * 6
        y: scene.height * 0.16
        color: "#fff4c2"
        opacity: 0.9
    }
    // Hills
    Repeater {
        model: 3
        Rectangle {
            required property int index
            width: scene.width * (0.9 + index * 0.25)
            height: width * 0.5
            radius: width / 2
            x: -scene.width * 0.2 + index * scene.width * 0.35 - drift.value * (3 + index * 2)
            y: scene.height * (0.5 + index * 0.06)
            color: ["#6d8f58", "#58784a", "#43623a"][index]
        }
    }
    // A house, so focusing has something to look at.
    Rectangle {
        x: scene.width * 0.24 - drift.value * 8; y: scene.height * 0.56
        width: scene.width * 0.2; height: width * 0.7
        color: "#e8e1d4"
        Rectangle { x: parent.width * 0.38; y: parent.height * 0.4; width: parent.width * 0.24; height: parent.height * 0.6; color: "#7a4b2a" }
    }
    Canvas {
        x: scene.width * 0.22 - drift.value * 8; y: scene.height * 0.56 - scene.width * 0.12
        width: scene.width * 0.24; height: scene.width * 0.12
        onPaint: {
            const c = getContext("2d"); c.reset()
            c.fillStyle = "#a8432d"
            c.beginPath(); c.moveTo(0, height); c.lineTo(width / 2, 0); c.lineTo(width, height); c.closePath(); c.fill()
        }
    }

    NumberAnimation on opacity { from: 0.92; to: 1; duration: 1 }
    QtObject {
        id: drift
        property real value: 0
        SequentialAnimation on value {
            loops: Animation.Infinite
            NumberAnimation { from: -1; to: 1; duration: 4000; easing.type: Easing.InOutSine }
            NumberAnimation { from: 1; to: -1; duration: 4000; easing.type: Easing.InOutSine }
        }
    }
}
