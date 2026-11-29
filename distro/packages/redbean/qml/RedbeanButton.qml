import QtQuick
import Quickshell

Rectangle {
    id: button
    property string label: ""
    property string iconName: ""
    property bool emphasized: false
    property bool selected: false
    property bool compact: false
    signal triggered()

    implicitWidth: content.implicitWidth + (compact ? 18 : 26)
    implicitHeight: compact ? 34 : 40
    radius: 10
    color: mouse.pressed ? "#315e60" : (emphasized || selected ? (mouse.containsMouse ? "#247b78" : "#176964") : (mouse.containsMouse || activeFocus ? "#29383e" : "#1d2a30"))
    border.width: activeFocus ? 2 : (emphasized || selected ? 1 : 0)
    border.color: activeFocus ? "#d3fff5" : "#398f89"
    focus: false
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Keys.onReturnPressed: triggered()
    Keys.onEnterPressed: triggered()
    Keys.onSpacePressed: triggered()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7
        Image {
            visible: button.iconName !== ""
            width: visible ? 18 : 0
            height: 18
            source: visible ? Quickshell.iconPath(button.iconName, "application-x-executable") : ""
            fillMode: Image.PreserveAspectFit
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: button.label
            color: "#f1f7f5"
            font.pixelSize: button.compact ? 12 : 13
            font.weight: button.emphasized ? Font.DemiBold : Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.triggered()
    }
}
