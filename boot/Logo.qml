import QtQuick

Item {
    id: mark
    property color color: "#c5bfff"
    width: 810
    height: 190
    Item {
        anchors.centerIn: parent
        width: parent.height
        height: width
        scale: 0.68
        opacity: 0
        ParallelAnimation {
            running: true
            NumberAnimation { target: emblem; property: "opacity"; to: 1; duration: 480 }
            NumberAnimation { target: emblem; property: "scale"; to: 1; duration: 920; easing.type: Easing.OutCubic }
        }
        id: emblem
        Repeater {
            model: 3
            Rectangle {
                required property int index
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -parent.height * 0.075
                width: parent.width * 0.72
                height: width * 0.42
                radius: height / 2
                color: "transparent"
                border.width: Math.max(1, parent.width * 0.019)
                border.color: ["#ffcead", "#c5bfff", "#8baaff"][index]
                rotation: index * 60
                NumberAnimation on rotation {
                    from: index * 60; to: index * 60 + 360
                    duration: 13500; loops: Animation.Infinite
                }
            }
        }
        Rectangle {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -parent.height * 0.075
            width: parent.width * 0.10
            height: width
            radius: width / 2
            color: "#fff1df"
        }
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width
            height: 4
            radius: 2
            color: "#506f77b0"
            Rectangle {
                width: parent.width * 0.29
                height: parent.height
                radius: 2
                color: "#ffcead"
                SequentialAnimation on x {
                    loops: Animation.Infinite
                    NumberAnimation { to: emblem.width * 0.71; duration: 1050; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 0; duration: 1050; easing.type: Easing.InOutSine }
                }
            }
        }
    }
}
