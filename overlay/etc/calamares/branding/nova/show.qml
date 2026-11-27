// Nova Installer slideshow (shown while Nova OS is being installed)
import QtQuick 2.0;
import calamares.slideshow 1.0;

Presentation {
    id: presentation

    // dark backdrop behind the slides (Presentation's default is white)
    Rectangle { anchors.fill: parent; color: "#0d0d16"; z: -1 }

    Timer {
        interval: 9000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    component NovaSlide: Slide {
        property string title
        property string body
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#151026" }
                GradientStop { position: 1.0; color: "#07141a" }
            }
            Image {
                id: logo
                source: "logo.png"
                width: 96; height: 96
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: parent.height * 0.14
            }
            Text {
                id: t
                text: title
                color: "#ffffff"
                font.pixelSize: 30
                font.weight: Font.DemiBold
                anchors.top: logo.bottom
                anchors.topMargin: 28
                anchors.horizontalCenter: parent.horizontalCenter
            }
            Text {
                text: body
                color: "#b9b9d0"
                font.pixelSize: 16
                wrapMode: Text.WordWrap
                horizontalAlignment: Text.AlignHCenter
                width: parent.width * 0.7
                anchors.top: t.bottom
                anchors.topMargin: 16
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    NovaSlide { title: "Welcome to Nova OS"; body: "A fast, private desktop built on Ubuntu 24.04 LTS — everything that runs on Ubuntu runs here." }
    NovaSlide { title: "Nova AI, on your machine"; body: "Ask it anything or tell it what to do: it creates files, writes projects and runs tasks — offline and private. Open it from the dock or type  ai  in the terminal." }
    NovaSlide { title: "Nova Arsenal"; body: "Real Kali Linux tools in an isolated container. Run  arsenal init  and use Metasploit, Burp Suite and more without ever breaking your system." }
    NovaSlide { title: "Your drivers, handled"; body: "Intel and AMD graphics work out of the box. NVIDIA drivers are installed automatically when you are online, or later from Nova Drivers." }
    NovaSlide { title: "Privacy built in"; body: "No telemetry, no snaps, random Wi-Fi MAC addresses, and Nova Ghost for one-click Tor." }
}
