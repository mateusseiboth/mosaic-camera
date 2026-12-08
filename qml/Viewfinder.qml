import QtQuick
import QtMultimedia
import Mosaic.Controls

// Full-screen viewfinder with the phone camera's side column on the right
// edge: settings, switch camera, flash, photo/video, the big shutter, and
// the last photo (opens the camera roll). Tap the picture to focus.
// Always dark with white controls, in both themes (the picture is behind).
Item {
    id: vf

    property var store              // CameraStore
    property var settings           // SettingsFlyout
    readonly property bool videoMode: mode === "video"
    property string mode: "photo"
    readonly property bool recording: recorder.recorderState === MediaRecorder.RecordingState || demoRecording
    property bool demoRecording: false
    property int recordSeconds: 0
    property int countdown: 0
    readonly property bool hasCamera: !store.demo && devices.videoInputs.length > 0
    property int cameraIndex: 0

    signal openRoll()
    signal openSettings()

    function stamp() { return "WP_" + Qt.formatDateTime(new Date(), "yyyyMMdd_HH_mm_ss") }

    // ---- Camera (QtMultimedia; on libcamera-only phones it runs under libcamerify)
    MediaDevices { id: devices }
    CaptureSession {
        id: session
        camera: Camera {
            id: camera
            active: vf.hasCamera && Qt.application.state === Qt.ApplicationActive
            cameraDevice: vf.hasCamera ? devices.videoInputs[vf.cameraIndex % devices.videoInputs.length] : devices.defaultVideoInput
            flashMode: flash.mode
            focusMode: Camera.FocusModeAuto
        }
        imageCapture: ImageCapture {
            id: imageCapture
            onImageSaved: (id, path) => vf.store.refresh()
            onErrorOccurred: (id, error, message) => console.warn("mosaic-camera: capture failed:", message)
        }
        recorder: MediaRecorder {
            id: recorder
            onRecorderStateChanged: if (recorderState === MediaRecorder.StoppedState) vf.store.refresh()
            onErrorOccurred: (error, message) => console.warn("mosaic-camera: recording failed:", message)
        }
        videoOutput: output
    }

    Rectangle { anchors.fill: parent; color: "black" }

    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: vf.hasCamera
    }
    DemoScene {
        id: demo
        anchors.fill: parent
        visible: vf.store.demo
    }

    Column {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -column.width / 2
        visible: !vf.store.demo && !vf.hasCamera
        spacing: Theme.margin
        width: parent.width * 0.7
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: "Nenhuma câmera encontrada"; textStyle: "mediumLarge"; color: "#ffffff" }
        Label {
            width: parent.width; horizontalAlignment: Text.AlignHCenter; textStyle: "subtle"; color: "#99ffffff"
            text: "Em telefones com libcamera, instale o pacote libcamera (com o libcamerify)."
        }
    }

    // ---- Grid lines (thirds)
    Item {
        anchors.fill: parent
        visible: vf.settings && vf.settings.grid
        Repeater {
            model: 2
            Rectangle { required property int index; x: vf.width * (index + 1) / 3; width: 1; height: vf.height; color: "#80ffffff" }
        }
        Repeater {
            model: 2
            Rectangle { required property int index; y: vf.height * (index + 1) / 3; height: 1; width: vf.width; color: "#80ffffff" }
        }
    }

    // ---- Tap to focus
    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: column.width
        onClicked: (m) => {
            focusRing.x = m.x - focusRing.width / 2
            focusRing.y = m.y - focusRing.height / 2
            focusAnim.restart()
            if (vf.hasCamera && camera.isFocusModeSupported(Camera.FocusModeAuto)) {
                camera.customFocusPoint = Qt.point(m.x / width, m.y / height)
            }
        }
    }
    Item {
        id: focusRing
        width: 80; height: 80
        opacity: 0
        // Four corner brackets, like the phone's focus square.
        Repeater {
            model: 4
            Item {
                required property int index
                width: 18; height: 18
                x: index % 2 === 0 ? 0 : focusRing.width - width
                y: index < 2 ? 0 : focusRing.height - height
                Rectangle { width: parent.width; height: 2; color: "#ffffff"; y: index < 2 ? 0 : parent.height - 2 }
                Rectangle { width: 2; height: parent.height; color: "#ffffff"; x: index % 2 === 0 ? 0 : parent.width - 2 }
            }
        }
        SequentialAnimation {
            id: focusAnim
            ParallelAnimation {
                NumberAnimation { target: focusRing; property: "opacity"; from: 0; to: 1; duration: 80 }
                NumberAnimation { target: focusRing; property: "scale"; from: 1.4; to: 1; duration: 200; easing.type: Easing.OutCubic }
            }
            PauseAnimation { duration: 700 }
            NumberAnimation { target: focusRing; property: "opacity"; to: 0; duration: 300 }
        }
    }

    // ---- Recording time (top centre) and self-timer countdown
    Row {
        anchors.top: parent.top
        anchors.topMargin: Theme.margin * 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -column.width / 2
        spacing: 8
        visible: vf.recording
        Rectangle {
            width: 12; height: 12; radius: 6; color: "#e51400"
            anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on opacity { running: vf.recording; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
        }
        Label {
            text: Math.floor(vf.recordSeconds / 60) + ":" + String(vf.recordSeconds % 60).padStart(2, "0")
            textStyle: "mediumLarge"
            color: "#ffffff"
            style: Text.Outline; styleColor: "#80000000"
        }
    }
    Timer { running: vf.recording; interval: 1000; repeat: true; onTriggered: vf.recordSeconds++ }

    Label {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -column.width / 2
        visible: vf.countdown > 0
        text: vf.countdown
        textStyle: "huge"
        color: "#ffffff"
        font.pixelSize: 140
        style: Text.Outline; styleColor: "#80000000"
    }
    Timer {
        id: countdownTimer
        interval: 1000; repeat: true
        onTriggered: { vf.countdown--; if (vf.countdown <= 0) { stop(); vf.takePhoto() } }
    }

    // White flash when a photo is taken.
    Rectangle {
        id: shotFlash
        anchors.fill: parent
        color: "white"
        opacity: 0
        NumberAnimation { id: shotAnim; target: shotFlash; property: "opacity"; from: 0.8; to: 0; duration: 250 }
    }

    // ---- Actions
    function shutter() {
        if (videoMode) { toggleRecording(); return }
        const t = settings ? settings.timer : 0
        if (t > 0 && countdown === 0) { countdown = t; countdownTimer.restart(); return }
        takePhoto()
    }
    function takePhoto() {
        const path = store.photoPath(stamp())
        shotAnim.restart()
        if (hasCamera) imageCapture.captureToFile(path)
        else if (store.demo) demo.grabToImage(r => { r.saveToFile(path); store.refresh() })
    }
    function toggleRecording() {
        if (recording) {
            if (hasCamera) recorder.stop()
            demoRecording = false
            return
        }
        recordSeconds = 0
        if (hasCamera) {
            recorder.outputLocation = "file://" + store.videoPath(stamp())
            recorder.record()
        } else if (store.demo) {
            demoRecording = true   // no file in demo mode
        }
    }

    // Flash cycles off → auto → on (photo); torch for video.
    QtObject {
        id: flash
        property int index: 0
        readonly property var modes: [Camera.FlashOff, Camera.FlashAuto, Camera.FlashOn]
        readonly property var icons: ["flash_off", "flash", "flash"]
        readonly property var labels: ["desligado", "automático", "ligado"]
        readonly property int mode: modes[index]
    }

    // ---- Side column (right edge)
    Rectangle {
        id: column
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        width: 78
        color: "#66000000"

        Column {
            anchors.top: parent.top
            anchors.topMargin: Theme.margin
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            // "…" settings
            Tilt {
                width: 62; height: 40
                onClicked: vf.openSettings()
                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater { model: 3; Rectangle { width: 4; height: 4; radius: 2; color: "#ffffff" } }
                }
            }
            RoundButton {
                icon: "camera_switch"
                enabled: vf.store.demo || devices.videoInputs.length > 1
                onClicked: vf.cameraIndex++
            }
            RoundButton {
                icon: flash.icons[flash.index]
                active: flash.index === 2
                onClicked: flash.index = (flash.index + 1) % 3
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: flash.labels[flash.index]
                color: "#ffffff"
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
        }

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 40
            spacing: Theme.margin

            // Photo / video
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 4
                Repeater {
                    model: [["photo", "camera"], ["video", "video"]]
                    Tilt {
                        id: m
                        required property var modelData
                        width: 44; height: 36
                        enabled: !vf.recording
                        onClicked: vf.mode = modelData[0]
                        Icon {
                            anchors.centerIn: parent
                            name: m.modelData[1]
                            size: 24
                            color: vf.mode === m.modelData[0] ? Theme.accent : "#ffffff"
                        }
                    }
                }
            }

            // The shutter: big white disc (red ring while recording).
            Tilt {
                id: shutterBtn
                width: 70; height: 70
                onClicked: vf.shutter()
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: shutterBtn.pressed ? Theme.accent : "white"
                    border.color: vf.recording ? "#e51400" : "#33000000"
                    border.width: vf.recording ? 6 : 2
                    Icon {
                        anchors.centerIn: parent
                        name: vf.videoMode ? "video" : "camera"
                        size: 30
                        color: shutterBtn.pressed ? "#ffffff" : "#000000"
                    }
                }
            }
        }

        // Last photo: opens the camera roll.
        Tilt {
            id: thumb
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.margin * 1.5
            anchors.horizontalCenter: parent.horizontalCenter
            width: 54; height: 54
            readonly property var photos: JSON.parse(vf.store.photosJson)
            visible: photos.length > 0
            onClicked: vf.openRoll()
            Rectangle {
                anchors.fill: parent
                color: "#33ffffff"
                border.color: "#ffffff"
                border.width: 2
                clip: true
                Image {
                    anchors.fill: parent
                    anchors.margins: 2
                    source: thumb.photos.length ? thumb.photos[0] : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(160, 160)
                    asynchronous: true
                }
            }
        }
    }

    // Volume up / camera key: shutter.
    focus: true
    Keys.onPressed: (e) => {
        if (e.key === Qt.Key_Camera || e.key === Qt.Key_VolumeUp || e.key === Qt.Key_Space) { vf.shutter(); e.accepted = true }
    }
}
