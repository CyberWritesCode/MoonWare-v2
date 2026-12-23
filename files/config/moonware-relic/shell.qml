import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

ShellRoot {
    id: root
    readonly property string file: Quickshell.env("HOME") + "/.config/moonware-relic/telemetry.py"
    property var d: ({})
    property var nv: ({})
    property var samples: []
    // RELIC_HUD=0 starts with the desktop HUD hidden (MoonWare v2). Unset keeps v1 behaviour.
    property bool hud: Quickshell.env("RELIC_HUD")!=="0"
    property bool opened: false
    property var target: null
    FileView { id: tintFile; path: (Quickshell.env("MOONWARE_ACCENT")||Quickshell.env("HOME")+"/MoonWare-v2/session/accent")+"/deck.json"; watchChanges: true; onFileChanged: reload() }
    readonly property var palette: { try { return JSON.parse(tintFile.text()) } catch(e) { return {} } }
    readonly property color cyan: palette.accent??"#55edfa"
    readonly property color red: palette.hot??"#ff5266"
    readonly property color muted: "#97aabd"
    readonly property color light: "#eef8ff"
    readonly property color yellow: "#f8e55a"
    function val(x,suffix="") { return x==null ? "—" : x+suffix }
    function rate(x) { return x==null ? "—" : x>=1024 ? (x/1024).toFixed(1)+" MiB/s" : Math.round(x)+" KiB/s" }
    function uptime() { let t=d.uptime||0;return Math.floor(t/3600)+"h "+Math.floor(t%3600/60)+"m" }
    function show() {
        target=Quickshell.screens.find(s=>s.name===Hyprland.focusedMonitor?.name)??null
        opened=true
    }
    function toggle() { if (opened) opened=false; else show() }
    onOpenedChanged: { if (opened) nvidia.running=true; else nv={} }
    Process {
        id: sensor
        command: ["python3",root.file]
        running: root.hud || root.opened
        stdout: SplitParser {
            onRead: s => {
                let v=JSON.parse(s)
                root.d=v
                root.samples=root.samples.slice(-44).concat([v])
            }
        }
    }
    Process {
        id: nvidia
        command: ["python3",root.file,"--nvidia"]
        stdout: SplitParser { onRead: s=>{if(root.opened)root.nv=JSON.parse(s)} }
    }
    Timer { interval: 3000; repeat: true; running: root.opened; onTriggered: nvidia.running=true }
    property string channel: ""
    readonly property var accents: ({COMMS:root.cyan, POWER:"#ff5266", FAULT:"#ff5266", UPDATE:"#cb96ff", DOWNLOAD:"#66ffbc", DEVICE:"#f8e55a"})
    Timer { id: clearChannel; interval: 3900; onTriggered: root.channel="" }
    IpcHandler {
        function transmission(kind: string): void {
            if(root.accents[kind]) { root.channel=kind; clearChannel.restart() }
        }
        target: "relic"
        function toggle(): void { root.toggle() }
        function open(): void { root.show() }
        function close(): void { root.opened=false }
        function hud(): void { root.hud=!root.hud }
        function status(): string { return JSON.stringify({hud:root.hud,open:root.opened,readings:root.samples.length,cpu:root.d.cpu,nvidia:root.nv}) }
    }
    component Label: Text {
        color: root.light
        font.family: "JetBrainsMono Nerd Font Mono"
        font.pixelSize: 13
        font.weight: Font.DemiBold
        verticalAlignment: Text.AlignVCenter
    }
    component Band: Item {
        id: band
        property int count: 22
        property real value: 0
        property color tint: root.cyan
        height: 9
        Row {
            spacing: 2
            Repeater {
                model: band.count
                Rectangle {
                    required property int index
                    width: (band.width-2*(band.count-1))/band.count
                    height: band.height
                    color: index<Math.round(band.value*band.count/100)?band.tint:"#263246"
                    Behavior on color { ColorAnimation { duration: 230 } }
                }
            }
        }
    }
    component Frame: Item {
        Canvas {
            anchors.fill: parent
            property color ink: root.cyan
            property color edge: root.red
            onInkChanged: requestPaint()
            onEdgeChanged: requestPaint()
            onPaint: {
                let g=getContext("2d"), w=width,h=height
                g.clearRect(0,0,w,h)
                g.beginPath();g.moveTo(1,17);g.lineTo(17,1);g.lineTo(w-1,1);g.lineTo(w-1,h-17)
                g.lineTo(w-17,h-1);g.lineTo(1,h-1);g.closePath()
                g.fillStyle="#f6080e19";g.fill();g.lineWidth=1.5;g.strokeStyle=Qt.darker(edge,1.5);g.stroke()
                g.fillStyle=edge;g.fillRect(17,1,w*.31,3);g.fillRect(1,18,3,36)
                g.fillStyle=ink;g.fillRect(w-82,h-4,64,3)
                for(let j=0;j<6;j++)g.fillRect(w-15-j*6,1,3,4)
            }
        }
    }
    PanelWindow {
        id: overlay
        screen: Quickshell.screens.find(s=>s.name==="eDP-1")??Quickshell.screens[0]
        visible: root.hud && !root.opened
        color: "transparent"
        WlrLayershell.namespace: "moonware-hud"
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        mask: Region { width:0; height:0 }
        anchors { right:true; top:true }
        margins { right:36; top:188 }
        implicitWidth: 302
        implicitHeight: 198
        Frame { anchors.fill: parent }
        Label { x:20;y:16;text:root.channel?"╱ INCOMING TRANSMISSION":"R E L I C";font.pixelSize:root.channel?12:18;color:root.channel?root.accents[root.channel]:root.red }
        Label { anchors.right: parent.right;anchors.rightMargin:19;y:20;text:root.channel || (root.d.nic?"NET  •  LINKED":"NET  /  LOCAL");color:root.channel?root.accents[root.channel]:root.cyan;font.pixelSize:11 }
        Rectangle { x:20;y:49;width:262;height:1;color:"#3a2637" }
        Repeater {
            model: ["CPU","iGPU","RAM","BAT"]
            Item {
                required property int index
                required property string modelData
                x:20;y:60+index*25;width:262;height:18
                property var n: [root.d.cpu,root.d.gpu,root.d.ram,root.d.battery][index]
                Label { text:parent.modelData;color:root.muted }
                Band { x:48;y:5;width:156;value:parent.n??0;tint:index===0?root.red:index===3?root.yellow:root.cyan }
                Label { anchors.right:parent.right;text:root.val(parent.n,"%") }
            }
        }
        Label { x:20;y:166;color:root.cyan;text:root.val(root.d.ct,"°C")+"  /  "+root.uptime();font.pixelSize:12 }
        Label { anchors.right:parent.right;anchors.rightMargin:19;y:166;color:root.muted;text:"SUPER + R";font.pixelSize:12 }
    }
    component Trace: Item {
        id: trace
        property string keyName
        property color tint
        property var history:root.samples
        onHistoryChanged: chart.requestPaint()
        Canvas {
            id:chart
            anchors.fill:parent
            onPaint:{
                let g=getContext("2d"),w=width,h=height,hist=trace.history
                g.clearRect(0,0,w,h);g.fillStyle="#1a2636"
                for(let i=0;i<5;i++)g.fillRect(0,i*(h-1)/4,w,1)
                for(let j=0;j<11;j++)g.fillRect(j*(w-1)/10,0,1,h)
                if(!hist.length)return
                g.beginPath()
                for(let a=0;a<hist.length;a++){
                    let x=w-3-(hist.length-a-1)*(w-6)/44,y=h-4-(hist[a][trace.keyName]??0)*(h-8)/100
                    if(a===0)g.moveTo(x,y);else g.lineTo(x,y)
                }
                g.strokeStyle=trace.tint;g.lineWidth=2;g.stroke()
                g.fillStyle=trace.tint;g.fillRect(w-6,h-7-(hist[hist.length-1][trace.keyName]??0)*(h-8)/100,6,6)
            }
        }
    }
    component Stat: Item {
        property string title
        property string value
        property color tint: root.light
        width:328;height:30
        Label { text: parent.title;color:root.muted;font.pixelSize:13 }
        Label { anchors.right:parent.right;text:parent.value;color:parent.tint;font.pixelSize:13 }
    }
    PanelWindow {
        id: panel
        screen: root.target
        visible:root.opened
        WlrLayershell.namespace: "moonware-diagnostics"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened?WlrKeyboardFocus.Exclusive:WlrKeyboardFocus.None
        exclusionMode:ExclusionMode.Ignore
        color:"#82030810"
        anchors { top:true;bottom:true;left:true;right:true }
        MouseArea { anchors.fill:parent;onClicked:root.opened=false }
        Item {
            id:card
            anchors.centerIn:parent
            width:784;height:548
            scale:Math.min(1,(parent.width-32)/width,(parent.height-32)/height)
            focus:true
            Keys.onEscapePressed:root.opened=false
            MouseArea {anchors.fill:parent}
            Frame { anchors.fill:parent }
            Label { x:35;y:25;text:"RELIC";font.pixelSize:30;color:root.red;font.letterSpacing:4 }
            Label { x:161;y:38;text:"//   SYSTEM DIAGNOSTICS";color:root.cyan;font.pixelSize:15 }
            Label { x:670;y:34;text:"ESC  ×";font.pixelSize:15;color:closeArea.containsMouse?root.red:root.muted
                MouseArea { id:closeArea;anchors.fill:parent;anchors.margins:-12;hoverEnabled:true;onClicked:root.opened=false }
            }
            Rectangle { x:35;y:78;width:714;height:1;color:"#593044" }
            Repeater {
                model:["PROCESSOR","MEMORY"]
                Item {
                    required property int index
                    required property string modelData
                    x:35+index*383;y:104;width:328;height:140
                    Label { text:parent.modelData; color:index?root.cyan:root.red;font.letterSpacing:1 }
                    Label { anchors.right:parent.right;y:-9;font.pixelSize:25;text:root.val(index?root.d.ram:root.d.cpu,"%") }
                    Trace { y:33;width:328;height:67;keyName:index?"ram":"cpu";tint:index?root.cyan:root.red }
                    Label { y:113;font.pixelSize:13;color:root.muted;text:index?root.val(root.d.used)+" / "+root.val(root.d.total," GiB"):"CPU   ·   "+root.val(root.d.ct,"°C") }
                }
            }
            Rectangle { x:35;y:262;width:714;height:1;color:"#27354a" }
            Column {
                x:35;y:284
                Stat { title:"GRAPHICS";value:"LOAD   /   TEMP";tint:root.red }
                Stat { title:"AMD graphics";value:root.val(root.d.gpu,"%")+"   /   "+root.val(root.d.gt,"°C") }
                Stat { title:"NVIDIA graphics";value:root.nv.load==null?(root.nv.state??"…"):root.nv.load+"%   /   "+root.val(root.nv.temp,"°C") }
                Stat { title:"Video memory";value:root.nv.vram==null?"—":root.nv.vram+" / "+root.nv.total+" MiB" }
                Item {width:1;height:14}
                Stat { title:"STORAGE";value:"FREE SPACE";tint:root.red }
                Stat { title:"System   /";value:root.val(root.d.root?.free," GiB") }
                Stat { title:"Home     /home";value:root.val(root.d.home?.free," GiB") }
            }
            Column {
                x:418;y:284
                Stat { title:"POWER";value:root.d.charging??"—";tint:root.yellow }
                Stat { title:"Battery";value:root.val(root.d.battery,"%")+"   /   "+root.val(root.d.power," W") }
                Stat { title:"Charge cycles";value:root.val(root.d.cycles) }
                Stat { title:"NVMe temperature";value:root.val(root.d.dt,"°C") }
                Item {width:1;height:14}
                Stat { title:"NETWORK";value:root.d.nic||"Offline";tint:root.cyan }
                Stat { title:"↓  Download"; value:root.rate(root.d.rx) }
                Stat { title:"↑  Upload"; value:root.rate(root.d.tx) }
            }
            Rectangle { x:35;y:507;width:714;height:1;color:"#27354a" }
            Label { x:35;y:518;text:"MOONWARE   /   "+root.uptime()+" UPTIME";color:root.muted;font.pixelSize:12 }
            Label { anchors.right:parent.right;anchors.rightMargin:35;y:518;text:"SUPER + H   /   TOGGLE HUD";color:root.cyan;font.pixelSize:12 }
        }
    }
}
