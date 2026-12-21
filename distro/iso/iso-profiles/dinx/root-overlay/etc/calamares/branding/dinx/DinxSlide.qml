/*
 * SPDX-FileCopyrightText: 2026 DINX Contributors
 * SPDX-License-Identifier: Apache-2.0
 */

import QtQuick 2.7

Item {
    id: slide

    property string eyebrow: ""
    property string title: ""
    property string body: ""
    property string number: ""
    property var facts: []
    property color accent: "#ff1744"

    Rectangle {
        anchors.fill: parent
        color: "#0b0d12"
    }

    Rectangle {
        x: 42
        y: 36
        width: 7
        height: 48
        radius: 3
        color: slide.accent
    }

    Image {
        x: 66
        y: 33
        width: 54
        height: 54
        source: "dinx-ray-mark.svg"
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    Text {
        x: 138
        y: 42
        text: slide.eyebrow
        color: "#9ba7ba"
        font.family: "Noto Sans"
        font.pointSize: 10
        font.weight: Font.DemiBold
        font.letterSpacing: 1.4
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 42
        y: 42
        text: slide.number
        color: slide.accent
        font.family: "Noto Sans"
        font.pointSize: 11
        font.weight: Font.DemiBold
    }

    Row {
        x: 42
        y: 124
        width: parent.width - 84
        spacing: 28

        Column {
            width: parent.width * 0.57
            spacing: 18

            Text {
                width: parent.width
                text: slide.title
                color: "#f5f7fb"
                font.family: "Noto Sans"
                font.pointSize: 27
                font.weight: Font.DemiBold
                lineHeight: 1.05
                wrapMode: Text.WordWrap
            }

            Text {
                width: parent.width
                text: slide.body
                color: "#c2cad7"
                font.family: "Noto Sans"
                font.pointSize: 13
                lineHeight: 1.2
                wrapMode: Text.WordWrap
            }
        }

        Rectangle {
            width: parent.width * 0.43 - 28
            height: 236
            radius: 18
            color: "#151a24"
            border.color: "#293345"
            border.width: 1

            Column {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 9

                Text {
                    text: "DINX"
                    color: slide.accent
                    font.family: "Noto Sans"
                    font.pointSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.6
                }

                Repeater {
                    model: slide.facts.length

                    Rectangle {
                        width: parent.width
                        height: 57
                        radius: 11
                        color: index === 0 ? "#202938" : "#10151d"
                        border.color: index === 0 ? slide.accent : "#293345"
                        border.width: 1

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 28
                            text: slide.facts[index]
                            color: index === 0 ? "#f5f7fb" : "#9ba7ba"
                            font.family: "Noto Sans"
                            font.pointSize: 11
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }
    }

    Text {
        x: 42
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        text: qsTr("DINX · Artix Linux · dinit")
        color: "#647086"
        font.family: "Noto Sans"
        font.pointSize: 9
    }
}
