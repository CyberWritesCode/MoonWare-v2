import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
ShellRoot {
    id: root
    readonly property string mode: Quickshell.env("MOONWARE_FX")
    readonly property bool testOnly: Quickshell.env("MOONWARE_OFFSCREEN")==="1"
    readonly property bool wake: mode==="wake"
    readonly property bool end: mode==="shutdown"
    readonly property int lengthMs: mode==="hibernate" ? 7350 : wake ? 1800 : end ? 5400 : mode==="restart" ? 2400 : 2950
    // Dogtown experiment: district colours. Other wallpapers keep the classic cyan and red.
    FileView { id: tint; path: Quickshell.env("HOME")+"/MoonWare-v2/session/accent/deck.json"; blockLoading: true }
    readonly property var palette: { try { const p=JSON.parse(tint.text()); return p.lab ? p : {} } catch(e) { return {} } }
    readonly property color ink: end ? (palette.hot??"#ff455f") : (palette.accent??"#55edfa")
    readonly property var beats: mode==="hibernate" ? [-1.4,-.7,-.06,.62,1.52,2.88,6.88] : wake ? [-1.4,0.12,0.93,1.48] : end ? [-1.5,-0.8,-0.15,0.5,1.29,2.4] : [-1.3,-0.7,-0.1,0.52,1.38,2.8]
    property real t: 0
    NumberAnimation on t { from: 0; to: root.lengthMs/1000; duration: root.lengthMs; running: true }
    Timer { running: true; interval: root.lengthMs+45; onTriggered: Qt.quit() }
    function pulse(x) {
        let v=0
        for(let b of beats){
            let d=x-b
            if(d<-.25 || d>.4)continue
            let a=wake?Math.min(1,.35+Math.max(0,b)*.6):Math.max(.18,1-Math.max(0,b)*.29)
            v+=a*(.12*Math.exp(-900*(d+.15)**2)-.18*Math.exp(-4800*(d+.035)**2)+Math.exp(-3400*d*d)-.34*Math.exp(-3000*(d-.04)**2)+.22*Math.exp(-260*(d-.21)**2))
        }
        return v
    }
            component Caption: Text {
                font.family: "JetBrainsMono Nerd Font"
                font.bold: true
                font.pixelSize: Math.max(12,parent.width*.016)
                color: root.ink
            }
    component Trace: Rectangle {
        color: "#080b14"
        opacity: root.wake ? .94*Math.min(1,(1.8-root.t)/.87) : Math.min(1,root.t*5)
        Item {
            anchors.centerIn: parent
            width: parent.width*.74
            height: parent.height*.55
            opacity: root.mode==="hibernate" ? Math.max(.38,1-root.t/8) : root.end ? Math.min(1,(5.32-root.t)*2) : 1
            Caption { text: "/// MOONWARE   /   RELIC" }
            Caption { anchors.right: parent.right; text: root.end && root.t>3.1 ? "000 BPM" : root.wake ? "LINK RESTORED" : root.mode==="hibernate" ? (root.t>2.88?"015 BPM":"LOW POWER") : root.mode==="suspend" ? "LOW POWER" : "BIOMON  01" }
            Canvas {
                id: graph
                anchors.fill: parent
                property real clock: root.t
                onClockChanged: requestPaint()
                onPaint: {
                    let c=getContext("2d"),w=width,h=height
                    c.clearRect(0,0,w,h)
                    c.fillStyle=root.ink;c.globalAlpha=.13
                    for(let i=0;i<60;i++)c.fillRect(i*w/60,h*.19,1,h*.64)
                    for(let i=0;i<17;i++)c.fillRect(0,h*(.19+.04*i),w,1)
                    c.beginPath()
                    for(let j=0;j<=640;j++){
                        let x=j/640
                        c.lineTo(w*x,h*(.55-.31*root.pulse(clock+(x-1)*1.55)))
                    }
                    c.strokeStyle=root.ink;c.globalAlpha=.16;c.lineWidth=10;c.stroke()
                    c.globalAlpha=1;c.lineWidth=3;c.stroke()
                }
            }
            Caption {
                anchors.bottom: parent.bottom
                font.pixelSize: parent.width*.041
                text: root.wake ? "SESSION ONLINE" : root.end ? (root.t>3.65?"CONNECTION TERMINATED":"FLATLINE") : root.mode==="restart" ? "RESTARTING" : root.mode==="hibernate" ? "HIBERNATING" : "ENTERING STANDBY"
            }
        }
    }
    Variants {
        model: root.testOnly ? [] : Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            color: "transparent"
            anchors { top:true; bottom:true; left:true; right:true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "moonware-power"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            mask: Region { width:0; height:0 }
            Trace { anchors.fill: parent }
        }
    }
    // Render the same component into a hidden window during smoke tests.
    FloatingWindow {
        visible: false
        implicitWidth: 960
        implicitHeight: 540
        Loader { anchors.fill: parent; active: root.testOnly; sourceComponent: Trace {} }
    }
}
