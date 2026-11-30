import QtQuick
import Quickshell

Rectangle {
    id: button
    property string label: ""
    property string iconName: ""
    property string accessibleName: ""
    property bool emphasized: false
    property bool selected: false
    property bool compact: false
    property bool alignLeft: false
    property bool flat: false
    property bool dark: true
    property bool rounded: true
    signal triggered()
    signal secondaryTriggered()
    signal middleTriggered()
    signal wheelUp()
    signal wheelDown()

    implicitWidth: content.implicitWidth + (compact ? 16 : 24)
    implicitHeight: compact ? 32 : 38
    radius: rounded ? 8 : 0
    color: flat && !mouse.containsMouse && !selected && !activeFocus && !emphasized
        ? "transparent"
        : mouse.pressed
            ? (emphasized || selected ? (dark ? "#4a76d8" : "#224bb5") : (dark ? "#383844" : "#d4d4de"))
            : (emphasized || selected
                ? (mouse.containsMouse ? (dark ? "#6e98f8" : "#2c5cd4") : (dark ? "#5b8af5" : "#3b6ee8"))
                : (mouse.containsMouse || activeFocus ? (dark ? "#2e2e38" : "#e0e0e8") : (dark ? "#22222a" : "#ebebf0")))
    border.width: activeFocus ? 2 : (emphasized || selected ? 1 : 0)
    border.color: activeFocus ? (dark ? "#8ab4f8" : "#224bb5") : (dark ? "#7aa2f7" : "#3b6ee8")
    scale: mouse.pressed ? 0.96 : 1.0
    Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    focus: false
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: accessibleName !== "" ? accessibleName : label
    Keys.onReturnPressed: triggered()
    Keys.onEnterPressed: triggered()
    Keys.onSpacePressed: triggered()

    Row {
        id: content
        anchors.verticalCenter: parent.verticalCenter
        x: button.alignLeft ? 12 : Math.round((button.width - width) / 2)
        spacing: 7
        scale: mouse.containsMouse ? 1.12 : 1.0
        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        Image {
            visible: button.iconName !== ""
            width: visible ? 18 : 0
            height: 18
            sourceSize.width: 18
            sourceSize.height: 18
            source: visible ? Quickshell.iconPath(button.iconName, "application-x-executable") : ""
            fillMode: Image.PreserveAspectFit
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: button.label
            color: (button.emphasized || button.selected) ? "#ffffff" : (button.dark ? "#f2f2f5" : "#18181c")
            font.pixelSize: button.compact ? 12 : 13
            font.weight: button.emphasized ? Font.DemiBold : Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) button.secondaryTriggered()
            else if (mouse.button === Qt.MiddleButton) button.middleTriggered()
            else button.triggered()
        }
        onWheel: wheel => {
            if (wheel.angleDelta.y > 0) button.wheelUp()
            else if (wheel.angleDelta.y < 0) button.wheelDown()
        }
    }
}
