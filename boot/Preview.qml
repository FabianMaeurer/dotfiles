import QtQuick
Window {
    visible: true
    width: 540; height: 320
    color: "#10152e"
    Logo { anchors.centerIn: parent }
    Timer { running: true; interval: 2600; onTriggered: Qt.quit() }
}
