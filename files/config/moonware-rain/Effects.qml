import QtQuick
import QtQuick.Shapes

// One moving thing per theme. shell.qml draws the rain and the petals, everything else is here.
// Positions are fractions of the picture. Own themes have no cranes or chimneys, so there things start at an edge.
Item {
    id: fx
    property string name: "rain"
    property real t: 0
    property color accent: "#61eaf3"
    property color hot: "#ff526d"
    property color pop: "#f2e14c"
    property bool own: false
    // Same number in, same "random" number out, from 0 to 1.
    function rnd(n) { const v=Math.sin(n*127.1+3.7)*43758.5453; return v-Math.floor(v) }

    component Beam: Shape {
        id: beam
        property color ink: "white"
        property real length: 600
        property real spread: 60
        property real strength: .2
        width: 1; height: 1
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: -beam.length
                GradientStop { position: 0; color: Qt.alpha(beam.ink,beam.strength) }
                GradientStop { position: 1; color: Qt.alpha(beam.ink,0) }
            }
            startX: -3; startY: 0
            PathLine { x: -beam.spread; y: -beam.length }
            PathLine { x: beam.spread; y: -beam.length }
            PathLine { x: 3; y: 0 }
        }
    }
    component Haze: Rectangle {
        id: haze
        property color ink: "white"
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(haze.ink,0) }
            GradientStop { position: .5; color: haze.ink }
            GradientStop { position: 1; color: Qt.alpha(haze.ink,0) }
        }
    }

    // A bank of fog or dust with soft edges.
    component Bank: Item {
        id: bank
        property color ink: "white"
        Repeater { model: 6; Haze { required property int index; ink: bank.ink; opacity: .3; width: bank.width*(1-index*.06); height: bank.height*(1-index*.16); anchors.centerIn: parent } }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: ({fog:fog,steam:steam,searchlights:searchlights,sparks:sparks,lanterns:lanterns,traffic:traffic,
            confetti:confetti,smoke:smoke,dust:dust,stars:stars,
        })[fx.name]??null
    }

    // Pacifica: sea fog and light on the water.
    Component { id: fog; Item {
        Repeater { model: 12; Bank {
            required property int index
            readonly property real way: (fx.rnd(index)+fx.t*(.006+.008*fx.rnd(index+50)))%1
            width: fx.width*(.45+.4*fx.rnd(index+20)); height: fx.height*(.05+.09*fx.rnd(index+30))
            x: way*(fx.width+width)-width; y: fx.height*(.48+.22*fx.rnd(index+40))+Math.sin(fx.t*.25+index)*8
            ink: Qt.tint(fx.accent,"#60ffffff"); opacity: .13+.12*fx.rnd(index+60)
        } }
        Repeater { model: 26; Rectangle {
            required property int index
            readonly property real beat: .5+.5*Math.sin(fx.t*(.6+.7*fx.rnd(index))+index*2.1)
            width: fx.width*(.015+.05*fx.rnd(index+11))*(.5+.5*beat); height: 2; radius: 1
            x: fx.width*fx.rnd(index+21)-width/2+Math.sin(fx.t*.4+index)*10; y: fx.height*(.815+.17*fx.rnd(index+31))
            color: index%5 ? fx.accent : fx.hot; opacity: .08+.34*beat
        } }
    } }

    // Kabuki: neon steam out of the street.
    Component { id: steam; Item {
        Repeater { model: 110; Rectangle {
            required property int index
            readonly property int vent: index%5
            readonly property real cycle: (Math.floor(index/5)+.6*fx.rnd(index))/22+fx.t*(.085+.012*vent)
            readonly property real way: cycle%1
            width: fx.width*(.012+.06*way); height: width; radius: width/2
            x: fx.width*[.12,.29,.5,.7,.9][vent]-width/2+Math.sin(fx.t*.5+vent)*30*way+(fx.rnd(index+9)-.5)*70*way
            y: fx.height*((fx.own ? 1 : .775)-.27*way)-height/2
            color: vent%2 ? fx.accent : fx.hot; opacity: .15*Math.min(1,way*7)*(1-way)
        } }
    } }

    // Dogtown: searchlights from the top of the pyramid, on top of the rain.
    Component { id: searchlights; Item {
        Repeater { model: 3; Beam {
            required property int index
            x: fx.own ? fx.width*[.2,.5,.8][index] : fx.width*.5; y: fx.height*(fx.own ? 1 : .283)
            length: fx.width*(fx.own ? .6 : .42); spread: length*.075; strength: .26
            ink: index===1 ? fx.hot : fx.accent
            rotation: [-48,4,50][index]+Math.sin(fx.t*[.23,.17,.2][index]+index*2)*[26,34,26][index]
            transformOrigin: Item.TopLeft
        } }
    } }

    // Watson: welding on the cranes.
    Component { id: sparks; Item {
        Repeater { model: 3; Item {
            id: torch
            required property int index
            readonly property real shift: fx.t*.16+index*.37
            readonly property int job: Math.floor(shift)
            // Weld for a part of each round, with gaps, and pick another spot on the crane every time.
            readonly property bool lit: shift%1<.55 && Math.sin(fx.t*9+index*5)>-.75
            readonly property var spots: fx.own ? [[.1+.8*fx.rnd(job+index*9),0]] : [[[.262,.446],[.325,.44],[.445,.548]],[[.698,.485],[.76,.49],[.59,.572]],[[.41,.446],[.56,.487],[.698,.57]]][index]
            readonly property var spot: spots[Math.floor(fx.rnd(job+index*31)*spots.length)]
            x: spot[0]*fx.width; y: spot[1]*fx.height
            Rectangle { width: 54; height: 54; radius: 27; x: -27; y: -27; color: fx.pop; opacity: torch.lit ? .10+.12*fx.rnd(Math.floor(fx.t*20)) : 0 }
            Rectangle { width: 9; height: 9; radius: 5; x: -4; y: -4; color: "#fff6dc"; opacity: torch.lit ? .6+.4*fx.rnd(Math.floor(fx.t*22)) : 0 }
            Repeater { model: 22; Rectangle {
                required property int index
                readonly property real cycle: fx.rnd(index+torch.index*40)+fx.t*(.55+.35*fx.rnd(index+80))
                readonly property real way: cycle%1
                readonly property real side: (fx.rnd(index*7+Math.floor(cycle))-.5)*2
                // A spark that left the torch while it was lit keeps falling after it goes out.
                property bool alive: false
                property int lap: Math.floor(cycle)
                onLapChanged: alive=torch.lit
                width: 2.8; height: 5+11*way; radius: 1
                x: side*fx.width*.035*way; y: fx.height*(-.03*way*(1+fx.rnd(index))+.26*way*way)
                rotation: -side*28*(1-way)
                color: way<.3 ? "#fff1c4" : way<.65 ? fx.pop : fx.hot; opacity: alive ? 1-way*way : 0
            } }
        } }
    } }

    // Westbrook: paper lanterns.
    Component { id: lanterns; Item {
        Repeater { model: 20; Item {
            id: lamp
            required property int index
            readonly property real near: fx.rnd(index+5)
            readonly property real cycle: fx.rnd(index)+fx.t*(.011+.012*near)
            readonly property real way: cycle%1
            readonly property real size: 9+15*near
            x: fx.width*((fx.rnd(index*3+Math.floor(cycle)))+.03*Math.sin(cycle*13+index)); y: fx.height*(.84-.92*way)
            rotation: 5*Math.sin(fx.t*.7+index)
            opacity: Math.min(1,way*7,(1-way)*7)*(.55+.45*near)*(.86+.14*Math.sin(fx.t*2.3+index*4))
            Rectangle { width: lamp.size*3.4; height: width; radius: width/2; x: -width/2; y: -width/2; color: fx.pop; opacity: .07 }
            Rectangle { width: lamp.size*2; height: width; radius: width/2; x: -width/2; y: -width/2; color: fx.pop; opacity: .10 }
            Rectangle {
                width: lamp.size; height: lamp.size*1.25; radius: width*.28; x: -width/2; y: -height/2
                gradient: Gradient { GradientStop { position: 0; color: fx.hot } GradientStop { position: 1; color: "#ffe9b8" } }
            }
        } }
    } }

    // City Center: air traffic. Cars disappear behind the towers.
    Component { id: traffic; Item {
        Repeater { model: 30; Item {
            id: car
            required property int index
            readonly property int lane: index%5
            readonly property int dir: lane%2 ? -1 : 1
            readonly property real way: (fx.rnd(index)+fx.t*(.022+.012*lane+.006*fx.rnd(index+15)))%1
            readonly property real at: dir>0 ? way : 1-way
            readonly property real level: [.13,.2,.27,.36,.43][lane]
            readonly property real size: 1+.35*lane
            readonly property bool hidden: !fx.own && (Math.abs(at-.5)<.012+.09*Math.max(0,level-.1) || (level>.33 && Math.abs(at-.5)<.13))
            x: at*fx.width; y: fx.height*level+Math.sin(fx.t*.6+index)*3
            opacity: hidden ? 0 : .9
            Behavior on opacity { NumberAnimation { duration: 140 } }
            Rectangle {
                width: 34*car.size; height: 1.6*car.size; radius: 1; x: car.dir>0 ? -width : 0; y: -height/2; rotation: car.dir>0 ? 0 : 180
                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: Qt.alpha(fx.hot,0) } GradientStop { position: 1; color: Qt.alpha(car.dir>0 ? fx.pop : fx.hot,.8) } }
            }
            Rectangle { width: 5*car.size; height: 2.4*car.size; radius: height/2; x: -width/2; y: -height/2; color: car.dir>0 ? "#ffffff" : Qt.lighter(fx.hot,1.3) }
        } }
    } }

    // Heywood: slow confetti and fireflies.
    Component { id: confetti; Item {
        Repeater { model: 34; Rectangle {
            required property int index
            readonly property real near: fx.rnd(index+3)
            readonly property real cycle: fx.rnd(index)+fx.t*(.028+.022*near)
            readonly property real way: cycle%1
            width: 6+6*near; height: width*(.25+.75*Math.abs(Math.sin(fx.t*(1.2+near)+index))); radius: 1
            x: fx.width*(.12+.76*fx.rnd(index*5+Math.floor(cycle)))+Math.sin(cycle*17+index)*30; y: fx.height*(.08+.72*way)
            rotation: 60*Math.sin(cycle*11+index)+index*40
            color: [fx.accent,fx.hot,fx.pop,"#ff6f91"][index%4]; opacity: .75*Math.min(1,way*8,(1-way)*8)
        } }
        Repeater { model: 22; Item {
            id: fly
            required property int index
            x: fx.width*(fx.rnd(index+41)+.03*Math.sin(fx.t*(.21+.1*fx.rnd(index))+index*3)); y: fx.height*(.55+.22*fx.rnd(index+61)+.025*Math.sin(fx.t*.37+index*5))
            opacity: Math.pow(Math.max(0,Math.sin(fx.t*(.7+.5*fx.rnd(index+7))+index*2)),2)
            Rectangle { width: 20; height: 20; radius: 10; x: -10; y: -10; color: fx.pop; opacity: .16 }
            Rectangle { width: 5; height: 5; radius: 3; x: -2; y: -2; color: fx.pop }
        } }
    } }

    // Santo Domingo: the chimneys work, embers in the air.
    Component { id: smoke; Item {
        Repeater { model: 60; Rectangle {
            required property int index
            readonly property int stack: index%5
            readonly property var flue: fx.own ? [.1+.2*stack,1,.03] : [[.427,.352,.034],[.567,.402,.028],[.495,.25,.007],[.511,.29,.007],[.636,.345,.006]][stack]
            readonly property real cycle: fx.rnd(index)+fx.t*(.04+.02*fx.rnd(index+90))
            readonly property real way: cycle%1
            width: fx.width*(flue[2]*(.8+.6*fx.rnd(index+8))+.05*way); height: width; radius: width/2
            x: fx.width*(flue[0]+(fx.rnd(index+4)-.5)*flue[2]+.13*way*way)-width/2+Math.sin(fx.t*.3+index)*10*way; y: fx.height*(flue[1]-.33*way)-height/2
            color: Qt.tint(fx.accent,"#a0403028"); opacity: .2*Math.min(1,way*9)*(1-way)
        } }
        Repeater { model: 30; Rectangle {
            required property int index
            readonly property real cycle: fx.rnd(index+13)+fx.t*(.05+.05*fx.rnd(index+23))
            readonly property real way: cycle%1
            width: 2+2.5*fx.rnd(index+33); height: width; radius: width/2
            x: fx.width*(.05+.9*fx.rnd(index*3+Math.floor(cycle))+.05*way)+Math.sin(cycle*21+index)*18; y: fx.height*(.8-.6*way)
            color: index%3 ? fx.hot : fx.pop; opacity: Math.min(1,way*8)*(1-way)*(.6+.4*Math.sin(fx.t*7+index*3))
        } }
    } }

    // Badlands: wind, sand and a tumbleweed.
    Component { id: dust; Item {
        readonly property real gust: .75+.25*Math.sin(fx.t*.31)
        id: desert
        Repeater { model: 8; Bank {
            required property int index
            readonly property real way: (fx.rnd(index)+fx.t*(.03+.03*fx.rnd(index+50)))%1
            width: fx.width*(.5+.4*fx.rnd(index+20)); height: fx.height*(.07+.1*fx.rnd(index+30))
            x: way*(fx.width+width)-width; y: fx.height*(.55+.17*fx.rnd(index+40))
            ink: fx.accent; opacity: .24*desert.gust
        } }
        Repeater { model: 70; Haze {
            required property int index
            readonly property real near: fx.rnd(index+6)
            readonly property real way: (fx.rnd(index)+fx.t*(.1+.22*near))%1
            width: 14+70*near; height: 1+1.4*near
            x: way*(fx.width+width)-width; y: fx.height*(.3+.62*Math.sqrt(fx.rnd(index+16)))+Math.sin(way*14+index)*12
            ink: index%4 ? fx.accent : fx.pop; opacity: (.2+.5*near)*desert.gust
        } }
        Canvas {
            id: weed
            readonly property real way: (fx.t%26)/9
            readonly property real hop: Math.abs(Math.sin(way*17))
            visible: way<1
            width: fx.height*.05; height: width
            x: way*(fx.width+2*width)-width; y: fx.height*.79-height-hop*fx.height*.035
            rotation: way*1900
            onPaint: {
                const c=getContext("2d"), r=width/2; c.reset(); c.translate(r,r); c.lineWidth=Math.max(1,r/14)
                for(let i=0;i<16;i++) {
                    c.strokeStyle=i%3 ? "#8a5a3c" : "#c08a5c"; c.beginPath()
                    const a=r*(.12+.82*fx.rnd(i)), b=r*(.12+.82*fx.rnd(i+30)); c.ellipse(-a,-b,2*a,2*b); c.stroke(); c.rotate(.7)
                }
            }
        }
    } }

    // Moon: almost still. Stars, and one falls now and then.
    Component { id: stars; Item {
        Repeater { model: 70; Rectangle {
            required property int index
            readonly property real px: fx.rnd(index+2)
            readonly property real py: .02+.42*fx.rnd(index+72)
            readonly property bool free: fx.own || Math.hypot((px-.5)*16/9,py-.37)>.34
            visible: free
            width: 1.5+2.2*fx.rnd(index+12); height: width; radius: width/2
            x: px*fx.width; y: py*fx.height
            color: index%4 ? "#e9e2ff" : fx.hot; opacity: .15+.75*Math.pow(.5+.5*Math.sin(fx.t*(.5+.9*fx.rnd(index+22))+index*7),3)
        } }
        Repeater { model: 2; Haze {
            id: star
            required property int index
            // One round of 11 or 17 seconds, the fall itself takes about one.
            readonly property real round: fx.t/[11,17][index]+.4*index
            readonly property int lap: Math.floor(round)
            readonly property real way: (round%1)*[11,17][index]/1.1
            readonly property bool west: fx.rnd(lap+index*50)<.5
            visible: way<1
            width: fx.width*.09; height: 2.4; ink: "#f3eeff"
            rotation: west ? 22 : 158
            x: fx.width*((west ? .02 : .98)+(west ? 1 : -1)*(.12*fx.rnd(lap+7)+.24*way))-width/2; y: fx.height*(.04+.12*fx.rnd(lap+17)+.17*way)
            opacity: Math.min(1,way*6,(1-way)*3)
        } }
    } }

}
