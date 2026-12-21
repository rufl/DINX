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
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("DINX LINUX")
            title: qsTr("A small distro for big ideas")
            body: qsTr("Artix Linux + dinit, with a lean Wayland desktop built for creating, gaming and giving capable hardware a second life.")
            number: qsTr("01 / 06")
            facts: [qsTr("ARTIX + DINIT"), qsTr("PURE WAYLAND"), qsTr("2 GB ISO")]
            accent: "#ff1744"
        }
    }

    Slide {
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE DESKTOP")
            title: qsTr("Work without the noise")
            body: qsTr("RediWM brings the compositor, shell, files, terminal and everyday controls into one focused flow.")
            number: qsTr("02 / 06")
            facts: [qsTr("REDIWM"), qsTr("LOW MEMORY"), qsTr("CLEAR WORKSPACE")]
            accent: "#ffb300"
        }
    }

    Slide {
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE TOOLBOX")
            title: qsTr("A full toolbox, already included")
            body: qsTr("Art, audio, video, office, AI, networking and storage tools arrive in the same compact download.")
            number: qsTr("03 / 06")
            facts: [qsTr("FULL SUITE"), qsTr("READY IN THE LIVE ISO"), qsTr("NO INSTALL REQUIRED")]
            accent: "#8fb8ff"
        }
    }

    Slide {
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("THE PROMISE")
            title: qsTr("Open source by default")
            body: qsTr("Every tool is free to use, open source and included without subscriptions, account walls or paid tiers.")
            number: qsTr("04 / 06")
            facts: [qsTr("FREE"), qsTr("OPEN SOURCE"), qsTr("NO SUBSCRIPTIONS")]
            accent: "#55d6a5"
        }
    }

    Slide {
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("YOUR FILES")
            title: qsTr("Your files stay yours")
            body: qsTr("NTFS read and write support is ready by default, with Pori for persistent mounts and tools that keep your workflow local.")
            number: qsTr("05 / 06")
            facts: [qsTr("NTFS READ / WRITE"), qsTr("PORI MOUNTS"), qsTr("LOCAL FIRST")]
            accent: "#c4b5fd"
        }
    }

    Slide {
        DinxSlide {
            anchors.fill: parent
            eyebrow: qsTr("BEFORE YOU INSTALL")
            title: qsTr("Ready when you are")
            body: qsTr("Back up important data, verify the ISO, write it with Rufus or Ventoy, and try DINX live before installing.")
            number: qsTr("06 / 06")
            facts: [qsTr("BACK UP FIRST"), qsTr("RUFUS / VENTOY"), qsTr("TRY LIVE FIRST")]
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
