import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    // Same district the login screen showed.
    FileView { id: current; path: Quickshell.env("HOME")+"/.cache/moonware-v2/current"; blockLoading: true }
    readonly property string district: { let n=current.text().trim(); return ["night-city","pacifica","kabuki","dogtown","watson","westbrook","city-center","heywood","santo-domingo","badlands","shizuka"].includes(n)?n:"night-city" }
    id: root
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "moonware-reveal"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { width: 0; height: 0 }
            Image {
                id: skyline
                anchors.fill: parent
                source: "file://"+Quickshell.env("HOME")+"/MoonWare-v2/session/walls/"+root.district+".png"
                fillMode: Image.PreserveAspectCrop
                smooth: true
                asynchronous: false
                SequentialAnimation {
                    running: skyline.status === Image.Ready
                    PauseAnimation { duration: 230 }
                    NumberAnimation {
                        target: skyline; property: "opacity"
                        from: 1; to: 0; duration: 860
                        easing.type: Easing.InOutCubic
                    }
                }
            }
        }
    }
    Timer { running: true; interval: 1350; onTriggered: Qt.quit() }
}
