import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Mpris

// MoonWare deck: volume/brightness OSD and the keybind sheet.
// Started on first use by session/osd. Displays only, never changes settings.
ShellRoot {
    id: root
    FileView { id: tintFile; path: (Quickshell.env("MOONWARE_ACCENT")||Quickshell.env("HOME")+"/MoonWare-v2/session/accent")+"/deck.json"; watchChanges: true; onFileChanged: reload() }
    readonly property var palette: { try { return JSON.parse(tintFile.text()) } catch(e) { return {} } }
    readonly property color yellow: palette.pop??"#f2e14c"
    readonly property color cyan: palette.accent??"#55edfa"
    readonly property color hot: palette.hot??"#ff5266"
    readonly property color red: "#ff5266"
    property bool player: false
    property var playerScreen: null
    readonly property var song: Mpris.players.values.find(p=>p.identity==="Spotify")??null
    onSongChanged: if(!song) player=false
    function clock(s) { s=Math.max(0,Math.floor(s||0)); return Math.floor(s/60)+":"+String(s%60).padStart(2,"0") }
    readonly property color muted: "#97aabd"
    readonly property color light: "#eef8ff"
    property string kind: "volume"
    property int level: 0
    property bool off: false
    property bool shown: false
    property bool keys: false
    property var osdScreen: null
    property var keyScreen: null
    readonly property color tint: off ? red : yellow
    readonly property var titles: ({volume:"AUDIO  //  OUTPUT", mic:"AUDIO  //  MIC", brightness:"DISPLAY  //  LUMA"})
    readonly property var icons: ({volume:"󰕾", mic:"󰍬", brightness:"󰃠"})
    readonly property var offIcons: ({volume:"󰝟", mic:"󰍭", brightness:"󰃞"})
    // MOONWARE_DECK_SCREEN pins tests to one output and never takes the keyboard.
    readonly property string pinned: Quickshell.env("MOONWARE_DECK_SCREEN")??""
    readonly property string focusName: pinned || (Hyprland.focusedMonitor?.name??"")
    function focused() { return Quickshell.screens.find(s=>s.name===focusName)??null }
    // Right after a cold start the focused monitor is not known yet.
    onFocusNameChanged: { if(shown && !osdScreen) osdScreen=focused(); if(keys && !keyScreen) keyScreen=focused(); if(player && !playerScreen) playerScreen=focused(); if(picked && !pickScreen) pickScreen=focused() }
    // Leave memory again when unused; session/osd restarts this on demand.
    Timer { id: idle; interval: 180000; running: !root.keys && !root.player; onTriggered: Qt.quit() }
    Timer { id: hide; interval: 1500; onTriggered: root.shown=false }
    property string picked: ""
    property var pickScreen: null
    Timer { id: unpick; interval: 4000; onTriggered: root.picked="" }
    function rgb(h) { return [1,3,5].map(i=>parseInt(h.substr(i,2),16)) }
    IpcHandler {
        target: "deck"
        function osd(kind: string, level: int, off: bool): void {
            if(!root.titles[kind]) return
            if(!root.shown) root.osdScreen=root.focused()
            root.kind=kind; root.level=Math.max(0,Math.min(100,level)); root.off=off
            root.shown=true; hide.restart(); idle.restart()
        }
        function colour(hex: string): void {
            if(!/^#[0-9A-Fa-f]{6}$/.test(hex)) return
            root.pickScreen=root.focused(); root.picked=hex; unpick.restart(); idle.restart()
        }
        function keys(): void { if(!root.keys) root.keyScreen=root.focused(); root.keys=!root.keys }
        function player(): void { if(!root.player) root.playerScreen=root.focused(); root.player=!root.player }
        function status(): string { return JSON.stringify({kind:root.kind,level:root.level,off:root.off,shown:root.shown,keys:root.keys,player:root.player,song:root.song?.trackTitle??"",groups:root.groups.length}) }
    }
    FileView { id: sheet; path: Quickshell.shellDir+"/keys.json"; watchChanges: true; onFileChanged: reload() }
    readonly property var groups: { try { return JSON.parse(sheet.text()) } catch(e) { return [] } }

    component Label: Text {
        color: root.light
        font.family: "JetBrainsMono Nerd Font Mono"
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
    component Scanlines: Canvas {
        anchors.fill: parent
        opacity: .22
        onPaint: { let g=getContext("2d"); g.clearRect(0,0,width,height); g.fillStyle="#000000"; for(let y=0;y<height;y+=3) g.fillRect(0,y,width,1) }
    }
    component Frame: Canvas {
        property color ink: root.yellow
        property color accent: root.hot
        anchors.fill: parent
        onAccentChanged: requestPaint()
        onInkChanged: requestPaint()
        onPaint: {
            let g=getContext("2d"),w=width,h=height
            g.clearRect(0,0,w,h)
            g.beginPath();g.moveTo(1,15);g.lineTo(15,1);g.lineTo(w-1,1);g.lineTo(w-1,h-15);g.lineTo(w-15,h-1);g.lineTo(1,h-1);g.closePath()
            g.fillStyle="#f5080b10";g.fill();g.lineWidth=1.5;g.globalAlpha=.55;g.strokeStyle=ink;g.stroke();g.globalAlpha=1
            g.fillStyle=ink;g.fillRect(15,1,Math.min(90,w*.25),3)
            g.fillStyle=accent;g.fillRect(w-75,h-4,56,3)
        }
    }

    PanelWindow {
        screen: root.osdScreen
        visible: root.osdScreen!==null && (root.shown || card.opacity>0)
        color: "transparent"
        WlrLayershell.namespace: "moonware-osd"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        mask: Region { width:0; height:0 }
        anchors.bottom: true
        margins.bottom: 82
        implicitWidth: 380
        implicitHeight: 92
        Item {
            id: card
            anchors.fill: parent
            opacity: root.shown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Frame { ink: root.tint }
            Label { x:18;y:20;width:42;font.pixelSize:34;color:root.tint;text:(root.off?root.offIcons:root.icons)[root.kind] }
            Label { x:72;y:16;color:root.tint;font.pixelSize:11;font.letterSpacing:1.5;text:root.titles[root.kind] }
            Label { anchors.right:parent.right;anchors.rightMargin:20;y:9;color:root.tint;font.pixelSize:20;text:root.off?"MUTE":root.level }
            Row {
                x:72;y:44;spacing:3
                Repeater {
                    model: 20
                    Rectangle {
                        required property int index
                        width:11.4;height:22
                        color: index<Math.round(root.level/5) ? (root.off?"#6b2632":root.yellow) : "#1d2028"
                        opacity: index<Math.round(root.level/5) ? .62+.38*index/19 : 1
                    }
                }
            }
            Scanlines {}
        }
    }

    LazyLoader { active: root.picked!=="" && root.pickScreen!==null
    PanelWindow {
        screen: root.pickScreen
        color: "transparent"
        WlrLayershell.namespace: "moonware-colour"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        mask: Region { width:0; height:0 }
        anchors.bottom: true
        margins.bottom: 82
        implicitWidth: 380
        implicitHeight: 112
        Frame {}
        Rectangle { x:20;y:20;width:72;height:72;color:root.picked;border.color:root.light;border.width:1 }
        Label { x:110;y:16;color:root.yellow;font.pixelSize:11;font.letterSpacing:1.5;text:"COLOUR  //  COPIED" }
        Label { x:110;y:34;font.pixelSize:26;text:root.picked }
        Label { x:110;y:74;color:root.muted;font.pixelSize:12;text:"RGB  "+root.rgb(root.picked).join("  ") }
        Scanlines {}
    }
    }

    LazyLoader { active: root.keys && root.keyScreen!==null
    PanelWindow {
        id: panel
        screen: root.keyScreen
        color: "#b8030508"
        WlrLayershell.namespace: "moonware-keys"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.pinned?WlrKeyboardFocus.None:WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        anchors { top:true;bottom:true;left:true;right:true }
        MouseArea { anchors.fill:parent;onClicked:root.keys=false }
        Item {
            anchors.centerIn: parent
            width: 1240; height: 610
            scale: Math.min(1,(panel.width-40)/width,(panel.height-40)/height)
            focus: true
            Keys.onEscapePressed: root.keys=false
            Frame {}
            Label { x:36;y:26;text:"KEYBINDS";font.pixelSize:28;font.letterSpacing:4;color:root.yellow }
            Label { x:250;y:40;text:"//   MOONWARE CONTROL MAP";color:root.cyan;font.pixelSize:14 }
            Label { anchors.right:parent.right;anchors.rightMargin:36;y:38;text:"ESC  ×";color:root.muted;font.pixelSize:14 }
            Rectangle { x:36;y:78;width:1168;height:1;color:"#4a4626" }
            Row {
                x:36;y:100;spacing:34
                Repeater {
                    model: 3
                    Column {
                        id: col
                        required property int index
                        width:366;spacing:22
                        Repeater {
                            model: root.groups.filter(g=>g.col===col.index)
                            Column {
                                id: group
                                required property var modelData
                                width:366;spacing:7
                                Label { text:"▮ "+group.modelData.name;color:root.hot;font.letterSpacing:2 }
                                Repeater {
                                    model: group.modelData.rows
                                    Item {
                                        required property var modelData
                                        width:366;height:22
                                        Rectangle { width:tag.implicitWidth+14;height:21;color:"#17170f";border.color:"#5c5628"
                                            Label { id:tag;anchors.centerIn:parent;text:modelData.k;color:root.yellow;font.pixelSize:12 } }
                                        Label { anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;text:modelData.t;font.pixelSize:12 }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Scanlines { opacity:.13 }
        }
    }
    }

    component Key: Rectangle {
        id: key
        property string glyph
        signal used()
        width:50;height:34;color:area.containsMouse?"#26343f":"#141c28";border.color:area.containsMouse?root.cyan:"#2b3d50"
        Label { anchors.centerIn:parent;text:key.glyph;font.pixelSize:20;color:root.cyan }
        MouseArea { id:area;anchors.fill:parent;hoverEnabled:true;onClicked:key.used() }
    }
    LazyLoader { active: root.player && root.playerScreen!==null && root.song!==null
    PanelWindow {
        id: deckWindow
        screen: root.playerScreen
        color: "transparent"
        WlrLayershell.namespace: "moonware-player"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        anchors { top:true; left:true }
        margins { top:44; left:372 }
        implicitWidth: 460
        implicitHeight: 184
        HyprlandFocusGrab { active: !root.pinned; windows: [deckWindow]; onCleared: root.player=false }
        Timer { interval:500; repeat:true; running:root.song?.isPlaying??false; onTriggered:root.song.positionChanged() }
        Frame { ink: root.cyan }
        Rectangle { x:20;y:22;width:140;height:140;color:"#141c28";border.color:"#2b3d50"
            Label { anchors.centerIn:parent;text:"󰝚";font.pixelSize:44;color:"#33475c" }
            Image { anchors.fill:parent;anchors.margins:1;source:root.song?.trackArtUrl??"";asynchronous:true;sourceSize.width:280;fillMode:Image.PreserveAspectCrop }
            Scanlines { opacity:.16 }
        }
        Label { x:178;y:22;text:"NOW PLAYING";color:root.hot;font.pixelSize:11;font.letterSpacing:2 }
        Label { x:178;y:42;width:262;elide:Text.ElideRight;text:root.song?.trackTitle??"";font.pixelSize:16;color:root.yellow }
        Label { x:178;y:66;width:262;elide:Text.ElideRight;text:root.song?.trackArtist??"";font.pixelSize:12;color:root.muted }
        Item { x:178;y:90;width:262;height:14
            readonly property real part: root.song && root.song.length>0 ? Math.min(1,root.song.position/root.song.length) : 0
            Rectangle { y:5;width:parent.width;height:5;color:"#1d2836" }
            Rectangle { y:5;width:parent.width*parent.part;height:5;color:root.cyan }
            MouseArea { anchors.fill:parent;onClicked:e=>{ if(root.song.canSeek) root.song.position=root.song.length*e.x/width } }
        }
        Label { x:178;y:105;text:root.clock(root.song?.position);font.pixelSize:11;color:root.muted }
        Label { x:178;y:105;width:262;horizontalAlignment:Text.AlignRight;text:root.clock(root.song?.length);font.pixelSize:11;color:root.muted }
        Row { x:228;y:128;spacing:6
            Key { glyph:"󰒮";onUsed:root.song.previous() }
            Key { glyph:root.song?.isPlaying?"󰏤":"󰐊";onUsed:root.song.togglePlaying() }
            Key { glyph:"󰒭";onUsed:root.song.next() }
        }
    }
    }
}
