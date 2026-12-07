import QtQuick
import QtQuick.Window
import Mosaic.Controls
import Mosaic.Camera

// Camera: viewfinder, and the camera roll one swipe to the left (as on the
// phone). Back closes the roll or the settings first, then quits.
Window {
    id: win
    width: 432
    height: 960
    visible: true
    visibility: Qt.platform.pluginName === "eglfs" ? Window.FullScreen : Window.Windowed
    color: Theme.background
    title: "Câmera"

    CameraStore { id: store }

    ListView {
        id: pages
        anchors.fill: parent
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        boundsBehavior: Flickable.StopAtBounds
        interactive: !settings.open && !viewfinder.recording
        model: ObjectModel {
            Viewfinder {
                id: viewfinder
                width: pages.width
                height: pages.height
                store: store
                settings: settings
                onOpenRoll: pages.currentIndex = 1
                onOpenSettings: settings.open = true
            }
            CameraRoll {
                width: pages.width
                height: pages.height
                store: store
            }
        }
    }

    SettingsFlyout {
        id: settings
        width: parent.width
        height: parent.height
    }

    Item {
        focus: true
        Keys.onPressed: (e) => {
            const back = e.key === Qt.Key_Back || e.key === Qt.Key_Escape
            if (!back) { viewfinder.Keys.pressed(e); return }
            e.accepted = true
            if (settings.open) settings.open = false
            else if (pages.currentIndex > 0) pages.currentIndex = 0
            else Qt.quit()
        }
    }

    // Development: `--screenshots=<dir>` walks through the screens.
    Timer {
        readonly property string dir: {
            const a = Qt.application.arguments.find(s => s.startsWith("--screenshots="))
            return a ? a.split("=")[1] : ""
        }
        property int step: 0
        interval: 1200
        repeat: true
        running: dir.length > 0
        onTriggered: {
            const save = n => win.contentItem.grabToImage(r => r.saveToFile(dir + "/" + n + ".png"))
            const steps = [
                () => save("viewfinder"),
                () => viewfinder.takePhoto(),
                () => { viewfinder.mode = "video"; viewfinder.toggleRecording() },
                () => {},
                () => save("recording"),
                () => { viewfinder.toggleRecording(); viewfinder.mode = "photo"; settings.open = true },
                () => save("settings"),
                () => { settings.open = false; pages.currentIndex = 1 },
                () => save("roll"),
            ]
            if (step < steps.length) steps[step]()
            else Qt.quit()
            step++
        }
    }
}
