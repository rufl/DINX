/*
 * SPDX-FileCopyrightText: 2026 DINX Contributors
 * SPDX-License-Identifier: Apache-2.0
 */

import QtQuick 2.7
import calamares.slideshow 1.0

Presentation {
    id: presentation

    loopSlides: true
    mouseNavigation: true
    arrowNavigation: true
    keyShortcutsEnabled: true
    titleColor: "#f5f7fb"
    textColor: "#c2cad7"
    fontFamily: "Noto Sans"

    Timer {
        interval: 6500
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE FIRST MOMENT")
            title: qsTr("A calmer place to begin")
            body: qsTr("DINX clears the runway: fewer layers between you and the work, without turning the desktop into a puzzle.")
            number: qsTr("01 / 06")
            facts: [qsTr("START WITH INTENT"), qsTr("LESS FRICTION"), qsTr("YOUR PACE")]
            accent: "#ff1744"
        }
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE DESKTOP")
            title: qsTr("Let the desktop recede")
            body: qsTr("RediWM keeps the room coherent: files, terminal, controls and windows belong to the same rhythm.")
            number: qsTr("02 / 06")
            facts: [qsTr("ONE RHYTHM"), qsTr("DIRECT HANDS"), qsTr("NO CLUTTER")]
            accent: "#ffb300"
        }
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE USEFUL CLOSE")
            title: qsTr("Keep the useful close")
            body: qsTr("The included tools are chosen for the moments that usually send you hunting: sketching, editing, making, moving and connecting.")
            number: qsTr("03 / 06")
            facts: [qsTr("MAKE"), qsTr("EDIT"), qsTr("MOVE")]
            accent: "#8fb8ff"
        }
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE LONG MIDDLE")
            title: qsTr("Built for the long middle")
            body: qsTr("DINX is for the hours after the novelty: a system you can inspect, shape and keep using when the project gets serious.")
            number: qsTr("04 / 06")
            facts: [qsTr("QUIET DEFAULTS"), qsTr("ROOM TO GROW"), qsTr("NO LOCK-IN")]
            accent: "#55d6a5"
        }
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("YOUR CONTEXT")
            title: qsTr("Your machine, your context")
            body: qsTr("Keep the files you already have in reach. Use the same tools across old and new hardware, local disks and shared Windows volumes.")
            number: qsTr("05 / 06")
            facts: [qsTr("NTFS READY"), qsTr("PERSISTENT MOUNTS"), qsTr("LOCAL BY DESIGN")]
            accent: "#c4b5fd"
        }
    }

    Slide {
        x: 0
        y: 0
        width: parent.width
        height: parent.height

        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE FIRST BOOT")
            title: qsTr("Make the first boot yours")
            body: qsTr("Choose your place, your language and your pace. DINX is not a finish line; it is a smaller starting point for the work you want to do next.")
            number: qsTr("06 / 06")
            facts: [qsTr("BACK UP FIRST"), qsTr("CHOOSE DELIBERATELY"), qsTr("START SMALL")]
            accent: "#ff7b72"
        }
    }

    function onActivate() {
        presentation.currentSlide = 0
    }

    function onLeave() {
        presentation.currentSlide = 0
    }
}
