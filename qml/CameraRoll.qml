import QtQuick
import Mosaic.Controls

// Camera roll: the photos taken, newest first, one per screen; swipe
// between them. Delete from the app bar. Black behind the photos, as in
// the full-screen photo viewer, in both themes.
Rectangle {
    id: roll
    property var store          // CameraStore
    readonly property var photos: store ? JSON.parse(store.photosJson) : []
    color: "#000000"

    Label {
        anchors.centerIn: parent
        visible: roll.photos.length === 0
        text: "Nenhuma foto ainda"
        textStyle: "mediumLarge"
        color: "#99ffffff"
    }

    ListView {
        id: list
        anchors.fill: parent
        anchors.bottomMargin: appBar.height
        orientation: ListView.Horizontal
        snapMode: ListView.SnapOneItem
        highlightRangeMode: ListView.StrictlyEnforceRange
        model: roll.photos
        clip: true
        delegate: Item {
            required property string modelData
            width: list.width
            height: list.height
            Image {
                anchors.fill: parent
                source: parent.modelData
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize.width: 1080
            }
        }
    }

    Label {
        anchors.top: parent.top
        anchors.topMargin: Theme.margin
        anchors.horizontalCenter: parent.horizontalCenter
        visible: roll.photos.length > 0
        text: (list.currentIndex + 1) + " de " + roll.photos.length
        textStyle: "subtle"
        color: "#99ffffff"
    }

    AppBar {
        id: appBar
        // Over the photos: a dark bar in both themes, glyphs stay white.
        color: "#cc000000"
        buttons: [
            AppBarButton {
                icon: "delete"; text: "excluir"
                enabled: roll.photos.length > 0
                onClicked: confirm.show()
            }
        ]
    }

    MessageBox {
        id: confirm
        title: "Excluir esta foto?"
        buttons: ["excluir", "cancelar"]
        onClosed: (i) => { if (i === 0) roll.store.remove(roll.photos[list.currentIndex]) }
    }
}
