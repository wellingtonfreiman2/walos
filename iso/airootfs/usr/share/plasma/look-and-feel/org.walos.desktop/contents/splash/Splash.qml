/*
    SPDX-FileCopyrightText: 2014 Marco Martin <mart@kde.org>
    Tema de splash WalOS, baseado no Splash.qml do Breeze.

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.kde.kirigami as Kirigami

Rectangle {
    id: root
    color: "#10171f"

    property int stage

    onStageChanged: {
        if (stage == 2) {
            introAnimation.running = true;
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: 0

        Image {
            id: logo
            readonly property real size: Kirigami.Units.gridUnit * 10

            anchors.centerIn: parent
            anchors.verticalCenterOffset: -Kirigami.Units.gridUnit * 3

            asynchronous: true
            source: "images/logo.png"
            sourceSize.width: size
            sourceSize.height: size
        }

        Text {
            id: welcomeText
            y: logo.y + logo.height + Kirigami.Units.largeSpacing
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Bem-Vindo"
            color: "#eff0f1"
            font.pixelSize: Kirigami.Units.gridUnit * 1.8
            font.bold: true
            Accessible.name: text
            Accessible.role: Accessible.StaticText
            textFormat: Text.PlainText
        }

        Rectangle {
            id: barBackground
            y: welcomeText.y + welcomeText.height + Kirigami.Units.largeSpacing * 2
            anchors.horizontalCenter: parent.horizontalCenter
            width: Kirigami.Units.gridUnit * 18
            height: Kirigami.Units.smallSpacing
            radius: height / 2
            color: "#2c3947"

            Rectangle {
                id: barFill
                width: 0
                height: parent.height
                radius: height / 2
                color: "#eff0f1"

                SequentialAnimation on width {
                    loops: Animation.Infinite
                    NumberAnimation {
                        from: 0
                        to: barBackground.width
                        duration: 1600
                        easing.type: Easing.InOutQuad
                    }
                    PauseAnimation { duration: 200 }
                }
            }
        }
    }

    OpacityAnimator {
        id: introAnimation
        running: false
        target: content
        from: 0
        to: 1
        duration: Kirigami.Units.veryLongDuration * 2
        easing.type: Easing.InOutQuad
    }
}
