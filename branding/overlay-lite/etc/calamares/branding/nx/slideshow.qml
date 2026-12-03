import QtQuick 2.0;

Presentation {
    id: presentation
    Timer {
        interval: 6000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }
    Slide {
        Image {
            id: background1
            source: "welcome.png"
            width: 467; height: 280
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
        Text {
            font.family: "Sans"
            font.pixelSize: 22
            color: "#171d42"
            anchors.horizontalCenter: background1.horizontalCenter
            anchors.top: background1.bottom
            anchors.topMargin: 12
            text: "Welcome to NX OS Lite 1.0 — Simple. Fast. Yours."
        }
    }
    Slide {
        Image {
            id: background2
            source: "logo.png"
            width: 280; height: 280
            fillMode: Image.PreserveAspectFit
            anchors.centerIn: parent
        }
        Text {
            font.family: "Sans"
            font.pixelSize: 18
            color: "#171d42"
            anchors.horizontalCenter: background2.horizontalCenter
            anchors.top: background2.bottom
            anchors.topMargin: 12
            text: "Drivers that detect themselves. A desktop that stays out of your way."
        }
    }
}
