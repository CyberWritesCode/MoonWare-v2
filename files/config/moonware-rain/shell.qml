import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower

// MoonWare live wallpaper. Drawn only on AC power and only on empty workspaces.
ShellRoot {
    id: root
    readonly property bool test: Quickshell.env("MOONWARE_RAIN_TEST")==="1"
    FileView { id: tint; path: (Quickshell.env("MOONWARE_ACCENT")||Quickshell.env("HOME")+"/MoonWare-v2/session/accent")+"/deck.json"; watchChanges: true; onFileChanged: reload() }
    readonly property var palette: { try { return JSON.parse(tint.text()) } catch(e) { return {} } }
    readonly property color accent: palette.accent??"#61eaf3"
    readonly property color hot: palette.hot??"#ff526d"
    // Dogtown is the test zone. Experiments below only exist while lab is true.
    // The glitches (storm, tearing windows, signal glitches) started there and run in every district since 2026-12-25.
    readonly property bool lab: palette.lab===true
    // Shizuka: no glitches, petals instead of rain, and a moon reflection that moves with the music.
    readonly property bool calm: palette.calm===true
    // What moves on this theme, see Effects.qml. Set by session/tint.
    readonly property string fx: palette.fx??(calm ? "petals" : "rain")
    property int liveScreens: 0
    property string levels: ""
    // Experiment 03: bass makes the rain heavier. 0 when quiet or outside Dogtown.
    readonly property real bass: lab && levels.length>5 ? (Number(levels[0])+Number(levels[1])+Number(levels[2])+Number(levels[3])+Number(levels[4]))/35 : 0
    // Signal storm when the wallpaper changes.
    property string district: ""
    signal storm()
    onPaletteChanged: {
        const n=palette.name??""
        if(!n) return
        if(district && n!==district && !palette.calm) storm()
        district=n
    }
    Process {
        running: (root.lab || root.calm) && root.liveScreens>0
        command: [Quickshell.env("HOME")+"/MoonWare-v2/session/nowplaying","--stream"]
        stdout: SplitParser { onRead: s=>root.levels=s }
        onRunningChanged: if(!running) root.levels=""
    }
    // Windows tear for a moment when they open or close. A fullscreen window on the same workspace turns it off.
    property var boxes: ({})
    property var fresh: []
    signal rip(var box)
    function snap() { if(scan.running) again.restart(); else scan.running=true }
    Timer { id: again; interval: 40; onTriggered: root.snap() }
    Process {
        id: scan
        command: ["hyprctl","clients","-j"]
        stdout: StdioCollector { onStreamFinished: {
            let next={}
            try {
                const all=JSON.parse(text), full=all.filter(c=>c.fullscreen>=2).map(c=>c.workspace.id)
                for(const c of all) if(c.mapped && !c.hidden) next[c.address]={x:c.at[0],y:c.at[1],w:c.size[0],h:c.size[1],ws:c.workspace.id,full:full.includes(c.workspace.id)}
            } catch(e) { return }
            root.boxes=next
            for(const a of root.fresh) if(next[a]) root.rip(next[a])
            root.fresh=[]
        } }
    }
    Component.onCompleted: snap()
    Connections {
        target: Hyprland
        function onRawEvent(e) {
            if(e.name==="openwindow") { root.fresh=root.fresh.concat("0x"+e.data.split(",")[0]); again.restart() }
            else if(e.name==="closewindow") { const b=root.boxes["0x"+e.data]; if(b) root.rip(b); again.restart() }
            else if(["activewindowv2","movewindowv2","changefloatingmode","fullscreen","workspacev2"].includes(e.name)) again.restart()
        }
    }
    Variants {
        model: Quickshell.screens
        Scope {
            id: rift
            required property var modelData
            property var box: null
            property int frames: 0
            Connections { target: root; function onRip(b) {
                const m=Hyprland.monitorFor(rift.modelData)
                if(root.calm || b.full || !m || m.activeWorkspace?.id!==b.ws) return
                rift.box=b; rift.frames=6; beat.restart()
            } }
            Timer { id: beat; interval: 45; repeat: true; onTriggered: if(--rift.frames<=0) { stop(); rift.box=null } }
            LazyLoader {
                active: rift.box!==null
                PanelWindow {
                    screen: rift.modelData
                    color: "transparent"
                    anchors { top:true; bottom:true; left:true; right:true }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "moonware-glitch"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    mask: Region { width:0; height:0 }
                    Item {
                        x: (rift.box?.x??0)-rift.modelData.x; y: (rift.box?.y??0)-rift.modelData.y
                        width: rift.box?.w??0; height: rift.box?.h??0
                        Repeater {
                            model: 16
                            Rectangle {
                                required property int index
                                readonly property real a: { rift.frames; return Math.random() }
                                readonly property real b: { rift.frames; return Math.random() }
                                x: (a*.7-.08)*parent.width; y: b*parent.height; width: parent.width*(.12+b*.4); height: 2+a*22
                                color: ["#05070c",root.accent,root.hot][index%3]; opacity: (index%3 ? .55 : .85)*Math.min(1,rift.frames/3)
                            }
                        }
                    }
                }
            }
        }
    }
    Variants {
        model: Quickshell.screens
        Scope {
            id: slot
            required property var modelData
            readonly property var space: Hyprland.monitorFor(modelData)?.activeWorkspace
            readonly property bool live: root.test || (!UPower.onBattery && !!space && space.toplevels.values.length===0)
            LazyLoader {
                active: slot.live
                PanelWindow {
                    id: win
                    screen: slot.modelData
                    color: "transparent"
                    anchors { top:true; bottom:true; left:true; right:true }
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "moonware-rain"
                    WlrLayershell.layer: WlrLayer.Bottom
                    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                    mask: Region { width:0; height:0 }
                    property real t: 0
                    Component.onCompleted: root.liveScreens++
                    Component.onDestruction: root.liveScreens--
                    // Experiment 01: skyline visualizer, standing on the road line.
                    Row {
                        visible: root.lab
                        x: 0; y: .776*win.height-height; height: 200
                        Repeater {
                            model: 24
                            Item {
                                id: bar
                                required property int index
                                readonly property int level: Number(root.levels[index]??0)
                                width: win.width/24; height: 200
                                Repeater {
                                    model: bar.level
                                    Rectangle {
                                        required property int index
                                        x: 8; y: 200-(index+1)*26; width: bar.width-16; height: 20
                                        color: index>4 ? root.hot : root.accent; opacity: .5-.03*index
                                    }
                                }
                            }
                        }
                    }
                    Item {
                        id: tear
                        anchors.fill: parent
                        visible: false
                        property int frames: 0
                        property int salt: 0
                        Connections { target: root; function onStorm() { tear.frames=11; tear.visible=true; tearing.restart() } }
                        Timer { id: tearing; interval: 50; repeat: true; onTriggered: { tear.salt++; if(--tear.frames<=0) { tear.visible=false; stop() } } }
                        Repeater {
                            model: 26
                            Rectangle {
                                required property int index
                                readonly property real a: { tear.salt; return Math.random() }
                                readonly property real b: { tear.salt; return Math.random() }
                                x: (a-.3)*win.width; y: b*win.height; width: win.width*(.25+a*.7); height: 3+b*46
                                color: ["#05070c",root.accent,root.hot][index%3]; opacity: index%3 ? .35 : .8
                            }
                        }
                    }
                    // Short signal glitches.
                    Item {
                        id: glitch
                        anchors.fill: parent
                        opacity: root.calm ? 0 : 1
                        visible: false
                        property int salt: 0
                        Repeater {
                            model: 7
                            Rectangle {
                                required property int index
                                readonly property real a: { glitch.salt; return Math.random() }
                                readonly property real b: { glitch.salt; return Math.random() }
                                x: a*win.width*.8; y: b*win.height; width: 120+a*620; height: 2+b*12
                                color: index%2 ? root.hot : root.accent; opacity: .3
                            }
                        }
                        Timer {
                            property int left: 0
                            interval: 6000; repeat: true; running: !root.calm
                            onTriggered: {
                                if(left<=0) left=5
                                left--; glitch.salt++; glitch.visible=left>0 && left!==2
                                interval=left>0 ? 55 : 9000+Math.random()*14000
                            }
                        }
                    }
                    Text {
                        visible: root.lab
                        x: .064*win.width; y: .165*win.height
                        text: "▲  TEST ZONE  /  EXPERIMENTAL"; color: root.hot
                        font.family: "JetBrainsMono Nerd Font"; font.pixelSize: 11; font.bold: true
                    }
                    Timer { interval: 40; repeat: true; running: true; onTriggered: win.t+=.04*(1+root.bass*1.3) }
                    Repeater {
                        model: root.fx==="rain" || root.fx==="searchlights" ? 70 : 0
                        Rectangle {
                            readonly property real near: Math.random()
                            readonly property real seed: Math.random()*9
                            readonly property real cycle: seed+win.t*(.55+near*.6)
                            width: 1+near*.8
                            x: ((index*.6180339+Math.floor(cycle)*.37)%1)*win.width
                            y: (cycle%1)*(win.height+120)-60
                            required property int index
                            color: root.accent; opacity: (.07+near*.17)*(1+root.bass*1.6)
                            height: (16+near*34)*(1+root.bass)
                        }
                    }
                    Effects { anchors.fill: parent; name: root.fx; t: win.t; accent: root.accent; hot: root.hot; pop: root.palette.pop??"#f2e14c"; own: root.palette.own===true }
                    // Moon reflection on the water.
                    Repeater {
                        model: root.palette.name==="shizuka" ? 16 : 0
                        Rectangle {
                            required property int index
                            readonly property int level: Number(root.levels[index]??0)
                            width: win.width*(.018+.004*(index%3)+level*.011); height: 3; radius: 2
                            x: .599*win.width-width/2+Math.sin(win.t*.7+index*1.3)*7; y: win.height*(.685+index*.0125)
                            color: "#f7ead6"; opacity: (.34-index*.014)*(.55+level*.07)
                            Behavior on width { NumberAnimation { duration: 320; easing.type: Easing.OutSine } }
                            Behavior on opacity { NumberAnimation { duration: 320 } }
                        }
                    }
                    // Falling petals, from the tree on the right towards the left.
                    Repeater {
                        model: root.fx==="petals" ? 36 : 0
                        Rectangle {
                            required property int index
                            readonly property real near: Math.random()
                            readonly property real seed: Math.random()*9
                            readonly property real cycle: seed+win.t*(.03+near*.025)
                            readonly property real way: cycle%1
                            readonly property real start: (index*.6180339+Math.floor(cycle)*.37)%1
                            width: 8+near*7; height: width*.55; radius: height/2
                            x: (.35+start*.8-way*.38)*win.width+Math.sin(cycle*19+index)*24
                            y: way*win.height*(.72+near*.26)
                            rotation: Math.sin(cycle*23+index)*70
                            color: index%3 ? root.accent : "#fbd9dc"; opacity: .8*Math.min(1,way*8,(1-way)*8)
                        }
                    }
                    // Dim the three building signs now and then, like failing neon. Only the built-in pictures have them, and the desert has none.
                    Repeater {
                        readonly property var signs: [[.078,.285,.06,.15],[.788,.21,.05,.13],[.872,.33,.05,.11]]
                        model: root.calm || root.palette.own || root.palette.name==="badlands" ? [] :
                            signs
                        Rectangle {
                            id: sign
                            required property var modelData
                            x: modelData[0]*win.width; y: modelData[1]*win.height
                            width: modelData[2]*win.width; height: modelData[3]*win.height
                            color: "#070912"; opacity: 0
                            property int blinks: 0
                            Timer {
                                interval: 3000+Math.random()*9000; running: true; repeat: true
                                onTriggered: {
                                    if(sign.blinks===0) sign.blinks=5+2*Math.floor(Math.random()*3)
                                    sign.blinks--
                                    sign.opacity=sign.blinks%2 ? .35+Math.random()*.35 : 0
                                    interval=sign.blinks ? 45+Math.random()*90 : (4000+Math.random()*12000)*(root.fx==="steam" ? .35 : 1)   // Kabuki flickers more
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
