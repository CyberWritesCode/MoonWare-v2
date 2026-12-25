//@ pragma UseQApplication
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

// MoonWare heavy bar: animated top bar and dock. Waybar is the light version.
// Started and supervised by session/bar, which brings Waybar back if this one dies.
ShellRoot {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string s: home+"/MoonWare-v2/session/"
    FileView { id: tint; path: (Quickshell.env("MOONWARE_ACCENT")||root.s+"accent")+"/deck.json"; watchChanges: true; onFileChanged: reload() }
    readonly property var palette: { try { return JSON.parse(tint.text()) } catch(e) { return {} } }
    property color accent: palette.accent??"#61eaf3"
    property color hot: palette.hot??"#ff526d"
    property color pop: palette.pop??"#f2e14c"
    property color dim: palette.dim??"#16323f"
    Behavior on accent { ColorAnimation { duration: 500 } }
    Behavior on hot { ColorAnimation { duration: 500 } }
    Behavior on pop { ColorAnimation { duration: 500 } }
    Behavior on dim { ColorAnimation { duration: 500 } }
    readonly property bool calm: palette.calm===true   // Shizuka: slower, no glitches
    readonly property bool saver: UPower.onBattery     // no idle animation on battery
    readonly property int pace: calm ? 700 : 260
    readonly property string face: "JetBrainsMono Nerd Font"
    readonly property color ink: "#080d18"
    readonly property color light: "#e6f2ff"
    readonly property color muted: "#7f93ab"
    // Hiding: on an empty workspace both bars slide away until the mouse is at their edge. Pinned keeps them, session/bar pin switches it.
    property bool pinned: Quickshell.env("MOONWARE_BAR_PINNED")==="1"
    IpcHandler { target: "bar"; function pin(on: bool): void { root.pinned=on } }
    // Growing an input region can fake a mouse leave, so closing first asks Hyprland where the mouse is.
    signal cursor(real x, real y)
    Process { id: curP; command: ["hyprctl","cursorpos"]; stdout: StdioCollector { onStreamFinished: { const p=text.split(","); root.cursor(Number(p[0]),Number(p[1])) } } }
    function sh(c) { Quickshell.execDetached(["sh","-c",c]) }

    // Music: Spotify, like the light bar. Levels come from session/nowplaying (AC power only).
    readonly property var song: Mpris.players.values.find(p=>p.identity==="Spotify")??null
    readonly property bool playing: song?.isPlaying??false
    property string levels: ""
    // One shared 25 fps beat for everything that moves all the time. Free-running animations would redraw at 144 Hz.
    property int openBars: 0
    property var lev: Array(24).fill(0)
    readonly property real beat: (lev[0]+lev[1]+lev[2]+lev[3])/28
    signal tick()
    Timer { interval: 40; repeat: true; running: root.openBars>0 && (root.playing || root.beat>.01); onTriggered: {
        const k=root.calm ? .12 : .42; root.lev=root.lev.map((v,i)=>{ const n=v+(Number(root.levels[i]??0)-v)*k; return n<.02 ? 0 : n }); root.tick() } }
    Process { running: root.playing; command: [root.s+"nowplaying","--stream"]; stdout: SplitParser { onRead: d=>root.levels=d } onRunningChanged: if(!running) root.levels="" }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [root.sink] }
    readonly property int volume: Math.round((sink?.audio?.volume??0)*100)
    readonly property bool mute: sink?.audio?.muted??false

    // State kept by other scripts. Each tells Waybar with a signal; here the files are watched or polled.
    property bool recording: false
    property var night: ({})
    property var sound: ({})
    property var net: ["",0]
    function json(t) { try { return JSON.parse(t) } catch(e) { return {} } }
    Process { id: recP; command: [root.s+"capture","badge"]; stdout: StdioCollector { onStreamFinished: root.recording=text.trim()!=="" } }
    Process { id: nightP; command: [root.s+"night","bar"]; stdout: StdioCollector { onStreamFinished: root.night=root.json(text) } }
    Process { id: soundP; command: ["sh","-c","[ -x ~/.local/bin/moonware-tekk-ab ] && exec ~/.local/bin/moonware-tekk-ab bar || echo '{}'"]; stdout: StdioCollector { onStreamFinished: root.sound=root.json(text) } }
    Process {
        id: netP
        command: ["sh","-c","d=$(ip -o route show default | awk '{for(i=1;i<NF;i++) if($i==\"dev\") {print $(i+1); exit}}'); [ -n \"$d\" ] || { echo 'off 0'; exit; }; if [ -d /sys/class/net/$d/wireless ]; then awk -v d=\"$d:\" '$1==d{printf \"wifi %d\\n\",$3*100/70}' /proc/net/wireless; else echo 'lan 100'; fi"]
        stdout: StdioCollector { onStreamFinished: { const p=text.trim().split(" "); root.net=[p[0]||"off",Math.min(100,Number(p[1]??0))] } }
    }
    FileView { path: Quickshell.env("XDG_RUNTIME_DIR")+"/hypr/"+Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")+"/mw-recorder"; watchChanges: true; printErrors: false; onFileChanged: { reload(); recP.running=true } }
    FileView { path: root.home+"/.cache/moonware-v2/night.json"; watchChanges: true; printErrors: false; onFileChanged: { reload(); nightP.running=true } }
    Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { soundP.running=true; netP.running=true; recP.running=true } }
    Timer { interval: 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: nightP.running=true }

    // CPU load for the graph, read from /proc only.
    property var load: Array(28).fill(0)
    property var last: [0,0]
    FileView { id: stat; path: "/proc/stat"; onLoaded: {
        const f=text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number), all=f.slice(0,8).reduce((a,b)=>a+b,0), idle=f[3]+f[4], d=all-root.last[0]
        if(root.last[0] && d>0) root.load=root.load.slice(1).concat(Math.max(0,Math.min(1,1-(idle-root.last[1])/d)))
        root.last=[all,idle]
    } }
    Timer { interval: root.saver ? 4000 : 1000; repeat: true; running: true; onTriggered: stat.reload() }
    SystemClock { id: clock; precision: SystemClock.Seconds }

    component Label: Text { color: root.light; font.family: root.face; font.pixelSize: 13; font.bold: true; verticalAlignment: Text.AlignVCenter }
    // Clickable block: grows a coloured line on hover.
    component Cell: Item {
        id: cell
        property alias text: tx.text
        property alias ink: tx.color
        property alias size: tx.font.pixelSize
        property string tip: ""
        property color line: root.accent
        property bool shown: true
        default property alias more: hold.data
        signal hit(int button)
        signal wheel(int way)
        height: parent?.height??40; clip: true
        width: shown ? Math.max(hold.childrenRect.width,tx.implicitWidth)+22 : 0
        visible: width>0
        Behavior on width { NumberAnimation { duration: root.pace; easing.type: Easing.OutCubic } }
        Rectangle { anchors.fill: parent; color: root.dim; opacity: ma.containsMouse ? .9 : 0; Behavior on opacity { NumberAnimation { duration: 160 } } }
        Rectangle { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } height: 2; width: ma.containsMouse ? parent.width : 0; color: cell.line; Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
        Label { id: tx; anchors.centerIn: parent; scale: ma.pressed ? .88 : 1; Behavior on scale { NumberAnimation { duration: 90 } } }
        Item { id: hold; anchors { left: parent.left; leftMargin: 11; top: parent.top; bottom: parent.bottom } width: childrenRect.width }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton|Qt.MiddleButton
            onClicked: e=>cell.hit(e.button); onWheel: e=>cell.wheel(e.angleDelta.y>0?1:-1)
            onContainsMouseChanged: if(cell.tip) root.hint(containsMouse ? cell : null, cell.tip) }
    }
    property var hintItem: null
    property string hintText: ""
    function hint(item,text) { hintItem=item; if(item) hintText=text }
    // Dock icon: grows near the mouse. dk is the state of its dock.
    component DockItem: Item {
        id: it
        property var dk: null
        property var app: null
        property string glyph: ""
        property color tint: root.accent
        property string cmd: ""
        property string alt: ""
        property string name: ""
        property bool fixed: false
        readonly property bool active: app?.wins.some(w=>w.activated)??false
        readonly property string icon: app ? Quickshell.iconPath(DesktopEntries.heuristicLookup(app.id)?.icon??app.id.toLowerCase(),true) : ""
        readonly property real big: (dk?.mx??-999)<-900 ? 1 : 1+.42*Math.max(0,1-Math.abs(x+30-dk.mx)/92)
        width: 44; height: 44
        Item {
            id: face
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 }
            width: 26; height: 26; transformOrigin: Item.Bottom; scale: it.big
            Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutQuad } }
            Image { anchors.fill: parent; visible: it.icon!==""; source: it.icon; sourceSize: Qt.size(64,64); mipmap: true }
            Label { anchors.centerIn: parent; visible: it.icon===""; text: it.glyph||(it.app?.id??"?")[0].toUpperCase(); color: it.tint; font.pixelSize: 19 }
            SequentialAnimation { id: hop; NumberAnimation { target: face; property: "anchors.bottomMargin"; to: 21; duration: 130; easing.type: Easing.OutQuad } NumberAnimation { target: face; property: "anchors.bottomMargin"; to: 9; duration: 330; easing.type: Easing.OutBounce } }
        }
        Row { visible: !!it.app; anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 } spacing: 3
            Repeater { model: Math.min(4,it.app?.wins.length??0); Rectangle { height: 3; radius: 1; width: it.active ? 24/Math.min(4,it.app.wins.length)-2 : 4; color: it.active ? root.accent : root.muted; Behavior on width { NumberAnimation { duration: root.pace } } } } }
        MouseArea { anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton
            onContainsMouseChanged: it.dk.tip(containsMouse ? it : null,it.app ? it.app.wins.map(w=>w.title||it.app.id).slice(0,4).join("\n") : it.name)
            onClicked: e=>{ if(!root.calm) hop.restart()
                if(it.app) { const w=it.app.wins, i=w.findIndex(w=>w.activated); w[(i+1)%w.length].activate() }
                else root.sh(e.button===Qt.RightButton && it.alt ? it.alt : it.cmd) } }
    }
    // Shizuka: three plates in the style of the dock. Little at rest, the rest unfolds under the mouse.
    readonly property color cream: "#b7cde4"
    component Soft: Text { color: root.cream; font.family: root.face; font.pixelSize: 13; font.bold: true; verticalAlignment: Text.AlignVCenter; height: 36 }
    component Island: Rectangle {
        id: isl
        default property alias parts: inner.data
        property bool open: false
        height: 36; radius: 7; color: "#f5090f1b"; clip: true
        border.color: open ? root.accent : "#354759"
        width: inner.width+20
        Behavior on border.color { ColorAnimation { duration: 300 } }
        HoverHandler { id: ih; onHoveredChanged: { if(hovered) { fold.stop(); isl.open=true } else fold.restart() } }
        Timer { id: fold; interval: 700; onTriggered: isl.open=false }
        Row { id: inner; x: 10; height: 36 }
    }
    component Fold: Item {
        id: fo
        default property alias parts: fr.data
        property bool on: false
        height: 36; clip: true; visible: width>0
        width: on ? fr.width : 0; opacity: on ? 1 : 0
        Behavior on width { NumberAnimation { duration: 480; easing.type: Easing.InOutCubic } }
        Behavior on opacity { NumberAnimation { duration: 420 } }
        Row { id: fr; height: 36 }
    }
    component Tap: Item {
        id: tap
        property string glyph: ""
        property color tone: root.cream
        property string tip: ""
        property int size: 16
        signal hit(int button)
        signal wheel(int way)
        width: 32; height: 36
        Text { anchors.centerIn: parent; text: tap.glyph; color: tm2.containsMouse ? root.accent : tap.tone; opacity: tm2.containsMouse ? 1 : .8; font.family: root.face; font.pixelSize: tap.size; Behavior on color { ColorAnimation { duration: 250 } } }
        MouseArea { id: tm2; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton|Qt.MiddleButton; onClicked: e=>tap.hit(e.button); onWheel: e=>tap.wheel(e.angleDelta.y>0 ? 1 : -1)
            onContainsMouseChanged: if(tap.tip) root.hint(containsMouse ? tap : null,tap.tip) }
    }
    // One digit of the clock: rolls to the new number.
    component Digit: Item {
        id: dg
        property string value: "0"
        width: 10; height: 20; clip: true
        Column { y: -20*Number(dg.value); Behavior on y { NumberAnimation { duration: root.calm ? 1100 : 450; easing.type: root.calm ? Easing.InOutSine : Easing.OutBack } }
            Repeater { model: 10; Label { required property int index; text: index; width: 10; height: 20; font.pixelSize: 15; horizontalAlignment: Text.AlignHCenter } } }
    }

    Variants {
        model: Quickshell.screens
        Scope {
            id: scr
            required property var modelData
            readonly property var mon: Hyprland.monitorFor(modelData)
            readonly property int here: mon?.activeWorkspace?.id??1
            // A real fullscreen window (not a maximised one): no bars and no edges, so nothing pops up in a game.
            readonly property bool full: mon?.activeWorkspace?.toplevels.values.some(t=>t.wayland?.fullscreen)??false
            readonly property bool rest: root.pinned || (mon?.activeWorkspace?.toplevels.values.length??0)>0

            PanelWindow {
                id: top
                screen: scr.modelData
                color: "transparent"
                anchors { top: true; left: true; right: true }
                implicitHeight: root.calm ? 54 : 40; exclusiveZone: root.calm ? 48 : 38
                QtObject { id: tk; property bool held: false; readonly property bool open: !scr.full && (scr.rest || held); onOpenChanged: root.openBars+=open ? 1 : -1 }
                WlrLayershell.namespace: "moonware-bar"
                WlrLayershell.layer: WlrLayer.Top
                mask: Region { width: top.width; height: tk.open ? (root.calm ? 50 : 38) : scr.full ? 0 : 2 }
                Item { anchors.fill: parent; HoverHandler { id: th; onHoveredChanged: { if(hovered) { topT.stop(); tk.held=true } else topT.restart() } } }
                Timer { id: topT; interval: 450; onTriggered: curP.running=true }
                Connections { target: root; function onCursor(x,y) { if(!tk.held || th.hovered || topT.running) return
                    const m=scr.modelData; if(x>=m.x && x<m.x+m.width && y>=m.y && y<m.y+(root.calm ? 52 : 40)) topT.restart(); else tk.held=false } }
                Item {
                id: skin
                width: parent.width; height: 40; y: tk.open ? 0 : -42; visible: y>-41 && !root.calm
                Behavior on y { NumberAnimation { duration: root.calm ? 600 : 260; easing.type: Easing.OutCubic } }
                Rectangle { width: parent.width; height: 38; color: root.ink; opacity: .96 }
                // The bottom line carries the music. When it is quiet, a light passes once a minute.
                Rectangle { y: 37; width: parent.width; height: 1; color: "#263948" }
                Row { y: 38; Repeater { model: 24; Rectangle { required property int index; readonly property real v: root.lev[index]; width: top.width/24; height: 2; color: index%6===5 ? root.hot : root.accent; opacity: v/8 } } }
                Rectangle {
                    visible: !root.saver && !root.playing
                    y: 37; width: 220; height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "transparent" } GradientStop { position: .5; color: root.accent } GradientStop { position: 1; color: "transparent" } }
                    x: -220
                    NumberAnimation on x { id: sweep; running: false; from: -220; to: top.width; duration: root.calm ? 9000 : 3500 }
                    Connections { target: clock; function onMinutesChanged() { if(!root.saver && !root.playing && tk.open) sweep.restart() } }
                }
                Row {
                    id: left
                    height: 38
                    Item {
                        width: 188; height: 38
                        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                            ShapePath { fillColor: brand.containsMouse ? Qt.lighter(root.accent,1.15) : root.accent; strokeWidth: -1; startX: 0; startY: 0
                                PathLine { x: 172; y: 0 } PathLine { x: 158; y: 38 } PathLine { x: 0; y: 38 } }
                            ShapePath { fillColor: root.hot; strokeWidth: -1; startX: 177; startY: 0
                                PathLine { x: 182; y: 0 } PathLine { x: 168; y: 38 } PathLine { x: 163; y: 38 } } }
                        Label { x: 15; height: 38; text: "◢"; color: root.ink; rotation: brand.containsMouse ? 360 : 0; Behavior on rotation { NumberAnimation { duration: 600; easing.type: Easing.OutBack } } }
                        Label { x: 38; height: 38; text: "MOONWARE"; color: root.ink; font.letterSpacing: brand.containsMouse ? 2 : .6; Behavior on font.letterSpacing { NumberAnimation { duration: 250 } } }
                        Label { x: 126; height: 38; text: "02"; color: root.ink; font.bold: false }
                        MouseArea { id: brand; width: 168; height: 38; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton
                            onClicked: e=>root.sh(e.button===Qt.RightButton ? "~/MoonWare-v2/session/wall next" : "rofi -config ~/MoonWare-v2/session/rofi/config.rasi -show drun") }
                    }
                    Item {
                        id: ws
                        readonly property var ids: { const a=[1,2,3,4,5]; for(const w of Hyprland.workspaces.values) if(w.id>0 && !a.includes(w.id)) a.push(w.id); return a.sort((x,y)=>x-y) }
                        width: ids.length*36; height: 38
                        Rectangle {
                            x: Math.max(0,ws.ids.indexOf(scr.here))*36; width: 36; height: 38
                            gradient: Gradient { GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: root.dim } }
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 3; color: root.accent }
                            Behavior on x { NumberAnimation { duration: root.calm ? 800 : 320; easing.type: root.calm ? Easing.InOutSine : Easing.OutBack } }
                        }
                        Repeater {
                            model: ws.ids
                            Label {
                                id: wl
                                required property int modelData
                                required property int index
                                readonly property var w: Hyprland.workspaces.values.find(w=>w.id===modelData)??null
                                x: index*36; width: 36; height: 38; horizontalAlignment: Text.AlignHCenter
                                text: String(modelData).padStart(2,"0")
                                color: w?.urgent ? "#ff6078" : modelData===scr.here ? root.accent : wm.containsMouse ? root.light : (w?.toplevels.values.length??0)>0 ? "#b5c5da" : "#55677b"
                                scale: modelData===scr.here ? 1.12 : 1
                                Behavior on scale { NumberAnimation { duration: root.pace } }
                                Behavior on color { ColorAnimation { duration: root.pace } }
                                Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 5 } spacing: 3
                                    Repeater { model: Math.min(4,wl.w?.toplevels.values.length??0); Rectangle { width: 3; height: 3; color: wl.modelData===scr.here ? root.hot : root.muted } } }
                                MouseArea { id: wm; anchors.fill: parent; hoverEnabled: true; onClicked: root.sh("hyprctl dispatch 'hl.dsp.focus({workspace="+wl.modelData+"})'") }
                            }
                        }
                        // Short glitch when the workspace changes.
                        Item { id: slip; anchors.fill: parent; visible: false; property int n: 0
                            Connections { target: scr; function onHereChanged() { if(!root.calm && !root.saver) { slip.n=5; slip.visible=true; slipT.restart() } } }
                            Timer { id: slipT; interval: 45; repeat: true; onTriggered: if(--slip.n<=0) { slip.visible=false; stop() } }
                            Repeater { model: 6; Rectangle { required property int index; readonly property real a: { slip.n; return Math.random() } readonly property real b: { slip.n; return Math.random() }
                                x: a*ws.width*.7; y: b*36; width: 14+b*60; height: 2+a*4; color: index%2 ? root.hot : root.accent; opacity: .75 } } }
                    }
                    Item { width: 12; height: 1 }
                    Item {
                        id: music
                        readonly property bool on: !!root.song && !!root.song.trackTitle
                        width: on ? 292 : 0; height: 38; clip: true; visible: width>0
                        opacity: root.playing ? 1 : .55
                        Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 400 } }
                        Rectangle { y: 4; width: 288; height: 30; color: "#121623"; Rectangle { width: 2; height: parent.height; color: root.pop } }
                        Image { x: 6; y: 6; width: 26; height: 26; source: root.song?.trackArtUrl??""; sourceSize: Qt.size(64,64); asynchronous: true; fillMode: Image.PreserveAspectCrop; scale: 1+root.beat*.08 }
                        Row { x: 40; y: 9; height: 20; spacing: 2
                            Repeater { model: 12; Rectangle { required property int index; readonly property real v: root.lev[index*2]; anchors.bottom: parent.bottom; width: 3; height: 2+v*2.5; color: v>5 ? root.hot : root.pop } } }
                        Item { x: 106; width: 174; height: 34; clip: true
                            Label { id: name; height: 34; font.pixelSize: 12; color: root.pop; text: (root.song?.trackTitle??"")+(root.song?.trackArtist ? "  /  "+root.song.trackArtist : "")
                                readonly property real over: Math.max(0,implicitWidth-170)
                                property int step: 0   // waits, scrolls to the end, waits, starts over
                                onTextChanged: { step=0; x=0 }
                                Connections { target: root; enabled: name.over>0 && !root.saver; function onTick() {
                                    const go=name.over/(root.calm ? .7 : 1.25); name.step++
                                    name.x=-Math.max(0,Math.min(name.over,(name.step-60)*name.over/go)); if(name.step>go+120) name.step=0 } } } }
                        Rectangle { x: 2; y: 32; height: 2; color: root.pop; width: 286*Math.min(1,(root.song?.position??0)/Math.max(1,root.song?.length??1)) }
                        Timer { interval: 1000; repeat: true; running: root.playing; onTriggered: root.song?.positionChanged() }
                        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton|Qt.RightButton|Qt.MiddleButton
                            onClicked: e=>{ if(e.button===Qt.RightButton) root.song?.next(); else if(e.button===Qt.MiddleButton) root.song?.togglePlaying(); else root.sh("~/MoonWare-v2/session/osd player") } }
                    }
                    Cell { shown: !!root.sound.text; text: root.sound.text??""; size: 12; tip: root.sound.tooltip??""
                        ink: ({fabrik:"#ff9a3d",iron:"#ff5a4a",roll:root.pop})[root.sound["class"]]??"#8d8a6a"
                        onHit: b=>{ root.sh("~/.local/bin/moonware-tekk-ab "+(b===Qt.RightButton ? "raw" : "toggle")); later.restart() }
                        Timer { id: later; interval: 500; onTriggered: soundP.running=true } }
                }
                Item {
                    id: mid
                    readonly property string hm: Qt.formatDateTime(clock.date,"HHmm")
                    anchors.horizontalCenter: parent.horizontalCenter; width: 268; height: 38
                    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                        ShapePath { fillColor: cm.containsMouse ? root.dim : "#111f31"; strokeWidth: -1; startX: 0; startY: 0; PathLine { x: 268; y: 0 } PathLine { x: 254; y: 38 } PathLine { x: 14; y: 38 } } }
                    Label { x: 32; height: 38; text: Qt.formatDateTime(clock.date,"ddd  dd MMM").toUpperCase(); color: root.muted; font.pixelSize: 12 }
                    Label { x: 142; height: 38; text: "//"; color: root.hot }
                    Row { x: 176; y: 9; Digit { value: mid.hm[0] } Digit { value: mid.hm[1] }
                        Label { text: ":"; width: 10; height: 20; font.pixelSize: 15; horizontalAlignment: Text.AlignHCenter; color: root.accent; opacity: root.saver || clock.seconds%2 ? 1 : .3 }
                        Digit { value: mid.hm[2] } Digit { value: mid.hm[3] } }
                    Rectangle { x: 14; y: 36; height: 2; width: 240*clock.seconds/59; color: root.accent }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; onClicked: root.sh("~/MoonWare-v2/session/calendar") }
                }
                Row {
                    anchors.right: parent.right; height: 38
                    Cell { shown: root.recording; text: "● REC"; ink: "#ff657d"; line: "#ff526d"; tip: "Stop screen recording"; onHit: { root.sh("~/MoonWare-v2/session/capture stop") }
                        opacity: root.recording && clock.seconds%2 ? .5 : 1 }
                    Item { // CPU graph
                        width: 92; height: 38; visible: scr.modelData.width>=1500
                        Canvas { id: graph; x: 6; y: 8; width: 80; height: 22
                            Connections { target: root; function onLoadChanged() { graph.requestPaint() } function onAccentChanged() { graph.requestPaint() } }
                            onPaint: { const c=getContext("2d"), v=root.load, n=v.length-1; c.reset(); c.beginPath(); c.moveTo(0,height)
                                for(let i=0;i<=n;i++) c.lineTo(i*width/n,height-1-v[i]*(height-3)); c.lineTo(width,height); c.closePath(); c.globalAlpha=.25; c.fillStyle=root.accent; c.fill()
                                c.globalAlpha=1; c.beginPath(); for(let i=0;i<=n;i++) { const y=height-1-v[i]*(height-3); i ? c.lineTo(i*width/n,y) : c.moveTo(0,y) } c.strokeStyle=v[n]>.85 ? "#ff6078" : root.accent; c.lineWidth=1.4; c.stroke() } }
                        MouseArea { id: gm; anchors.fill: parent; hoverEnabled: true; onContainsMouseChanged: root.hint(containsMouse ? parent : null,"CPU  "+Math.round(root.load[root.load.length-1]*100)+"%   /   Click for RELIC"); onClicked: root.sh("~/.local/bin/relic") }
                    }
                    Row { height: 38; spacing: 8; leftPadding: 6; rightPadding: 6; visible: SystemTray.items.values.length>0
                        Repeater { model: SystemTray.items
                            Image { id: ti; required property var modelData; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; sourceSize: Qt.size(36,36); source: modelData.icon; scale: tm.containsMouse ? 1.25 : 1; Behavior on scale { NumberAnimation { duration: 140 } }
                                MouseArea { id: tm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; acceptedButtons: Qt.LeftButton|Qt.RightButton|Qt.MiddleButton
                                    onContainsMouseChanged: root.hint(containsMouse ? ti : null,ti.modelData.tooltipTitle||ti.modelData.title||ti.modelData.id)
                                    onClicked: e=>{ const t=ti.modelData; if(e.button===Qt.MiddleButton) t.secondaryActivate(); else if((e.button===Qt.RightButton || t.onlyMenu) && t.hasMenu) { const p=ti.mapToItem(null,0,34); t.display(top,p.x,p.y) } else t.activate() } } } } }
                    Cell { ink: root.net[0]==="off" ? "#ff6078" : root.accent; text: root.net[0]==="wifi" ? "󰖩  "+root.net[1]+"%" : root.net[0]==="lan" ? "󰈀  LAN" : root.net[0]==="off" ? "󰖪  OFFLINE" : ""; onHit: root.sh("~/MoonWare-v2/session/center --connect") }
                    Cell { tip: "Scroll for volume   /   Right-click to mute"; onHit: b=>root.sh(b===Qt.RightButton ? "~/MoonWare-v2/session/osd mute" : "pavucontrol"); onWheel: w=>root.sh("~/MoonWare-v2/session/osd volume-"+(w>0 ? "up" : "down"))
                        Row { height: 38; spacing: 8
                            Label { height: 38; text: root.mute ? "󰝟" : "󰕾"; color: root.mute ? "#ff6078" : root.light }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 46; height: 5; color: "#22364e"; Rectangle { height: 5; width: 46*Math.min(100,root.volume)/100; color: root.mute ? root.muted : root.accent; Behavior on width { NumberAnimation { duration: 160 } } } }
                            Label { height: 38; width: 24; text: root.volume; font.pixelSize: 12 } } }
                    Cell { readonly property int p: PowerProfiles.profile; text: p===PowerProfile.PowerSaver ? "ECO" : p===PowerProfile.Performance ? "PERF" : "BAL"; ink: p===PowerProfile.PowerSaver ? "#91f6af" : p===PowerProfile.Performance ? "#ff7184" : root.accent; line: ink
                        tip: "Power mode   /   Click to change until the next mode change"
                        onHit: PowerProfiles.profile=p===PowerProfile.PowerSaver ? PowerProfile.Balanced : p===PowerProfile.Balanced && PowerProfiles.hasPerformanceProfile ? PowerProfile.Performance : PowerProfile.PowerSaver }
                    Cell { id: bat; readonly property var dev: UPower.displayDevice; readonly property int pct: Math.round((dev?.percentage??0)*100); readonly property color c: !root.saver ? root.accent : pct<=12 ? "#ff6078" : pct<=25 ? "#ffd363" : root.accent
                        shown: dev?.isLaptopBattery??false; tip: root.saver ? "On battery" : "Plugged in"
                        Row { height: 38; spacing: 7
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 28; height: 13; color: "transparent"; border.color: bat.c; border.width: 1
                                Rectangle { x: 2; y: 2; height: 9; width: 24*bat.pct/100; color: bat.c; Behavior on width { NumberAnimation { duration: 600 } }
                                    opacity: bat.dev?.state===UPowerDeviceState.Charging && clock.seconds%2 ? .5 : 1 } }
                            Label { height: 38; text: bat.pct+"%"; color: bat.c } } }
                    Cell { text: root.night.text??""; size: 16; ink: root.night["class"]==="on" ? "#ffb86b" : root.muted; tip: root.night.tooltip??""; onHit: root.sh("~/MoonWare-v2/session/night toggle") }
                    Cell { text: "󰒓"; size: 17; ink: root.accent; tip: "Control center   /   Super + Ctrl + C"; onHit: root.sh("~/MoonWare-v2/session/center") }
                    Item { width: 58; height: 38
                        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; ShapePath { fillColor: pm.containsMouse ? "#5c2236" : "#321926"; strokeWidth: -1; startX: 14; startY: 0; PathLine { x: 58; y: 0 } PathLine { x: 58; y: 38 } PathLine { x: 0; y: 38 } } }
                        Label { x: 8; width: 46; height: 38; horizontalAlignment: Text.AlignHCenter; text: "⏻"; color: "#ff647b"; font.pixelSize: 16 }
                        MouseArea { id: pm; anchors.fill: parent; hoverEnabled: true; onClicked: root.sh("bash ~/MoonWare-v2/session/hypr/session.sh") } }
                }
                }
                Item {
                    id: zen
                    width: parent.width; height: 36; y: tk.open ? 9 : -40; opacity: tk.open ? 1 : 0; visible: root.calm && y>-39
                    Behavior on y { NumberAnimation { duration: 700; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 700 } }
                    Island {   // workspaces in use, as dots
                        x: 14
                        Row { height: 36; spacing: 4
                            Repeater { model: ws.ids.filter(i=>i===scr.here || (Hyprland.workspaces.values.find(w=>w.id===i)?.toplevels.values.length??0)>0)
                                Item { id: dot; required property int modelData; readonly property bool me: modelData===scr.here; width: 30; height: 36
                                    Soft { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: dot.modelData; color: dot.me ? root.accent : dm.containsMouse ? root.light : root.cream; opacity: dot.me ? 1 : .7 }
                                    Rectangle { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 } height: 3; radius: 1; width: dot.me ? 18 : 4; color: dot.me ? root.accent : root.muted; Behavior on width { NumberAnimation { duration: 500; easing.type: Easing.InOutSine } } }
                                    MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; onClicked: root.sh("hyprctl dispatch 'hl.dsp.focus({workspace="+dot.modelData+"})'") } } } }
                    }
                    Island {   // clock and song
                        id: zc
                        readonly property bool song: !!root.song?.trackTitle
                        anchors.horizontalCenter: parent.horizontalCenter
                        Fold { on: zc.open && zc.song
                            Item { width: 38; height: 36; Image { anchors.verticalCenter: parent.verticalCenter; width: 26; height: 26; source: root.song?.trackArtUrl??""; sourceSize: Qt.size(64,64); asynchronous: true; fillMode: Image.PreserveAspectCrop } } }
                        Fold { on: zc.song && (root.playing || zc.open)
                            Soft { width: Math.min(implicitWidth,zc.open ? 300 : 190); text: (root.song?.trackTitle??"")+(zc.open && root.song?.trackArtist ? "  ·  "+root.song.trackArtist : ""); elide: Text.ElideRight; font.pixelSize: 13; opacity: .75
                                MouseArea { anchors.fill: parent; onClicked: root.sh("~/MoonWare-v2/session/osd player") } }
                            Item { width: 14; height: 1 } }
                        Fold { on: zc.open && zc.song
                            Tap { glyph: "\uf048"; size: 12; onHit: root.song?.previous() }
                            Tap { glyph: root.playing ? "\uf04c" : "\uf04b"; size: 12; tone: root.accent; onHit: root.song?.togglePlaying() }
                            Tap { glyph: "\uf051"; size: 12; onHit: root.song?.next() }
                            Item { width: 12; height: 1 } }
                        Soft { text: Qt.formatDateTime(clock.date,"HH:mm"); leftPadding: 6; rightPadding: 6; font.pixelSize: 15; color: root.light; MouseArea { anchors.fill: parent; onClicked: root.sh("~/MoonWare-v2/session/calendar") } }
                        Fold { on: zc.open; Soft { leftPadding: 14; text: Qt.formatDateTime(clock.date,"dddd d MMMM"); font.pixelSize: 13; opacity: .7 } }
                        Rectangle { parent: zc; visible: zc.open && zc.song; x: 18; y: 33; height: 2; radius: 1; color: root.accent; opacity: .7; width: (zc.width-36)*Math.min(1,(root.song?.position??0)/Math.max(1,root.song?.length??1)) }
                    }
                    Island {   // quiet status
                        id: zr
                        anchors { right: parent.right; rightMargin: 14 }
                        Tap { visible: root.recording; glyph: "●"; tone: "#ff657d"; tip: "Stop screen recording"; onHit: root.sh("~/MoonWare-v2/session/capture stop") }
                        Fold { on: zr.open
                            Repeater { model: SystemTray.items
                                Item { id: zt; required property var modelData; width: 30; height: 36
                                    Image { anchors.centerIn: parent; width: 17; height: 17; sourceSize: Qt.size(34,34); source: zt.modelData.icon; opacity: .85 }
                                    MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton|Qt.RightButton
                                        onClicked: e=>{ const t=zt.modelData; if((e.button===Qt.RightButton || t.onlyMenu) && t.hasMenu) { const p=zt.mapToItem(null,0,42); t.display(top,p.x,p.y) } else t.activate() } } } }
                            Tap { visible: !!root.sound.text; glyph: "󰓃"; tip: root.sound.tooltip??""; onHit: b=>{ root.sh("~/.local/bin/moonware-tekk-ab "+(b===Qt.RightButton ? "raw" : "toggle")); soundP.running=true } }
                            Tap { glyph: root.night.text??""; tone: root.night["class"]==="on" ? root.hot : root.cream; tip: root.night.tooltip??""; onHit: root.sh("~/MoonWare-v2/session/night toggle") }
                            Tap { glyph: root.mute ? "󰝟" : "󰕾"; tip: "Volume "+root.volume+"%   ·   Scroll to change"; onHit: b=>root.sh(b===Qt.RightButton ? "~/MoonWare-v2/session/osd mute" : "pavucontrol"); onWheel: w=>root.sh("~/MoonWare-v2/session/osd volume-"+(w>0 ? "up" : "down")) }
                            Tap { glyph: "󰒓"; tip: "Control center"; onHit: root.sh("~/MoonWare-v2/session/center") } }
                        Tap { glyph: root.net[0]==="wifi" ? "󰖩" : root.net[0]==="lan" ? "󰈀" : "󰖪"; tone: root.net[0]==="off" ? "#ff8a94" : root.cream; tip: root.net[0]==="wifi" ? "Wi-Fi "+root.net[1]+"%" : root.net[0]==="lan" ? "Wired" : "Offline"; onHit: root.sh("~/MoonWare-v2/session/center --connect") }
                        Soft { visible: UPower.displayDevice?.isLaptopBattery??false; leftPadding: 6; text: bat.pct+"%"; font.pixelSize: 13; opacity: root.saver && bat.pct<=25 ? 1 : .75; color: root.saver && bat.pct<=25 ? root.hot : root.cream }
                        Fold { on: zr.open; Item { width: 8; height: 1 } Tap { glyph: "⏻"; tone: "#ff8a94"; onHit: root.sh("bash ~/MoonWare-v2/session/hypr/session.sh") } }
                    }
                }
                PopupWindow {
                    id: tipw
                    readonly property bool mine: !!root.hintItem && root.hintItem.QsWindow.window===top
                    visible: mine && wait.done
                    anchor.window: top; anchor.rect.y: root.calm ? 54 : 44
                    anchor.rect.x: mine ? Math.max(6,Math.min(top.width-width-6,root.hintItem.mapToItem(null,0,0).x+root.hintItem.width/2-width/2)) : 0
                    implicitWidth: tl.implicitWidth+24; implicitHeight: tl.implicitHeight+14; color: "transparent"
                    Timer { id: wait; property bool done: false; interval: 450; onTriggered: done=true }
                    onMineChanged: { wait.done=false; if(mine) wait.restart(); else wait.stop() }
                    Rectangle { anchors.fill: parent; color: "#0c1523"; border.color: root.accent; radius: root.calm ? 7 : 0; Label { id: tl; anchors.centerIn: parent; text: root.hintText; font.pixelSize: 12; lineHeight: 1.25 } }
                }
            }

            PanelWindow {
                id: dock
                screen: scr.modelData
                color: "transparent"
                anchors.bottom: true
                implicitWidth: Math.min(scr.modelData.width,Math.max(700,plate.width+120)); implicitHeight: 104; exclusiveZone: 51
                WlrLayershell.namespace: "moonware-dock"
                WlrLayershell.layer: WlrLayer.Top
                mask: Region { item: edge }
                Item { id: edge; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter; width: plate.width; height: dk.open ? 51 : scr.full ? 0 : 2
                    HoverHandler { id: dh; onHoveredChanged: { if(hovered) { dockT.stop(); dk.held=true } else dockT.restart() } } }
                Timer { id: dockT; interval: 450; onTriggered: curP.running=true }
                Connections { target: root; function onCursor(x,y) { if(!dk.held || dh.hovered || dockT.running) return
                    const m=scr.modelData, w=plate.width/2+6; if(Math.abs(x-m.x-m.width/2)<w && y>=m.y+m.height-56 && y<=m.y+m.height) dockT.restart(); else dk.held=false } }
                Item {
                id: skinD
                width: parent.width; height: parent.height; y: dk.open ? 0 : 62; visible: y<61
                Behavior on y { NumberAnimation { duration: root.calm ? 600 : 260; easing.type: Easing.OutCubic } }
                QtObject {
                    id: dk
                    property bool held: false
                    readonly property bool open: !scr.full && (scr.rest || held)
                    property real mx: -999
                    // Windows grouped by app, in the order they opened.
                    readonly property var apps: { const g=[]; for(const t of ToplevelManager.toplevels.values) { const id=t.appId||"?"; let e=g.find(e=>e.id===id); if(!e) g.push(e={id:id,wins:[]}); e.wins.push(t) } return g }
                    function tip(item,text) { dtip.on=!!item; if(item) { dtip.text=text; dtip.at=item.x+rowD.x+plate.x+22 } }
                }
                Rectangle {
                    id: glowD
                    anchors { horizontalCenter: plate.horizontalCenter; bottom: plate.bottom; bottomMargin: -4 }
                    width: plate.width*(.5+root.beat*.55); height: 7; radius: 4; color: root.accent; opacity: root.playing ? .15+root.beat*.55 : 0
                }
                Rectangle {
                    id: plate
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 7 }
                    width: rowD.width+16; height: 44; color: "#f5090f1b"; border.color: dk.mx>-900 ? root.accent : "#354759"; radius: 7
                    Behavior on width { NumberAnimation { duration: root.pace; easing.type: Easing.OutCubic } }
                    Behavior on border.color { ColorAnimation { duration: 200 } }
                    HoverHandler { onPointChanged: dk.mx=hovered ? point.position.x : -999; onHoveredChanged: if(!hovered) dk.mx=-999 }
                    Row {
                        id: rowD
                        readonly property var state_: dk
                        x: 8; height: 44
                        DockItem { dk: rowD.state_; glyph: "󰣇"; tint: root.hot; cmd: "rofi -config ~/MoonWare-v2/session/rofi/config.rasi -show drun"; name: "Launch apps"; fixed: true }
                        Rectangle { width: 1; height: 26; anchors.verticalCenter: parent.verticalCenter; color: "#26394d" }
                        Repeater { model: ScriptModel { values: dk.apps??[]; objectProp: "id" } DockItem { dk: rowD.state_; required property var modelData; app: modelData } }
                        Rectangle { visible: (dk.apps?.length??0)>0; width: 1; height: 26; anchors.verticalCenter: parent.verticalCenter; color: "#26394d" }
                        DockItem { dk: rowD.state_; glyph: "\uf489"; tint: root.accent; cmd: "kitty -c ~/MoonWare-v2/session/kitty/kitty.conf"; name: "Terminal" }
                        DockItem { dk: rowD.state_; glyph: "\uf07b"; tint: "#b7cde4"; cmd: "dolphin"; name: "Files" }
                        DockItem { dk: rowD.state_; glyph: "󰹑"; tint: root.accent; cmd: "~/MoonWare-v2/session/capture menu"; alt: "~/MoonWare-v2/session/clips open"; name: "Capture  /  Right-click for clipboard history" }
                        DockItem { dk: rowD.state_; glyph: "\uf0f3"; tint: "#b7cde4"; cmd: "swaync-client -t"; name: "Notifications" }
                    }
                }
                }
                PopupWindow {
                    id: dtip
                    property alias text: dl.text
                    property real at: 0
                    property bool on: false
                    visible: on && text!==""
                    anchor.window: dock; anchor.rect.x: at-width/2; anchor.rect.y: 26-height
                    implicitWidth: Math.min(520,dl.implicitWidth+24); implicitHeight: dl.implicitHeight+12; color: "transparent"
                    Rectangle { anchors.fill: parent; color: "#0c1523"; border.color: root.accent; radius: root.calm ? 7 : 0; Label { id: dl; x: 12; anchors.verticalCenter: parent.verticalCenter; width: Math.min(496,implicitWidth); elide: Text.ElideRight; font.pixelSize: 12 } }
                }
            }
        }
    }
}
