/***************************************************************************
* Copyright (c) 2013 Abdurrahman AVCI <abdurrahmanavci@gmail.com>
*
* Permission is hereby granted, free of charge, to any person
* obtaining a copy of this software and associated documentation
* files (the "Software"), to deal in the Software without restriction,
* including without limitation the rights to use, copy, modify, merge,
* publish, distribute, sublicense, and/or sell copies of the Software,
* and to permit persons to whom the Software is furnished to do so,
* subject to the following conditions:
*
* The above copyright notice and this permission notice shall be included
* in all copies or substantial portions of the Software.
*
* THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
* OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
* FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
* THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR
* OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE,
* ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE
* OR OTHER DEALINGS IN THE SOFTWARE.
*
***************************************************************************/

import QtQuick 2.15
import QtCore
import SddmComponents 2.0

Rectangle {
    id: container
    width: 640
    height: 480

    LayoutMirroring.enabled: Qt.locale().textDirection == Qt.RightToLeft
    LayoutMirroring.childrenInherit: true

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property bool busy: false
    // Desktop wallpaper choice. Only a name is read, and only names in this list are accepted.
    Settings { id: choice; location: "file:///var/lib/moonware-greeter/theme.conf"; property string district: "night-city" }
    readonly property var palettes: ({
        "night-city": ["#55edfa","#ff5266"], "pacifica": ["#5cc8ff","#ff5c8a"],
        "kabuki": ["#ff7ac6","#b983ff"], "dogtown": ["#8dff6a","#ff8a3d"], "watson": ["#3fdcc8","#ff7a45"],
        "westbrook": ["#b992ff","#ff8fa8"],
        "city-center": ["#dbe7f7","#e0b04a"],
        "heywood": ["#ff9a6b","#35cfa0"],
        "santo-domingo": ["#ffc42e","#ff6a3a"],
        "badlands": ["#e8b98a","#5fc7d8"],
        "shizuka": ["#f3b3bd","#ecb56c"],
 })
    readonly property string district: palettes.hasOwnProperty(choice.district) ? choice.district : "night-city"
    readonly property color accent: palettes[district][0]
    readonly property color hot: palettes[district][1]
    readonly property color soft: Qt.lighter(accent,1.25)
    function stepSession(direction) {
        for (var n = sessionIndex + direction; n >= 0 && n < choices.count; n += direction) {
            if (choices.itemAt(n).available) { sessionIndex = n; return }
        }
    }
    function selectSession(n) {
        if (busy || n < 0 || n >= choices.count) return
        sessionIndex = n
        password.forceActiveFocus()
    }
    function submit() {
        if (busy) return
        if (!name.text.trim()) { name.forceActiveFocus(); return }
        if (!password.text.length) { password.forceActiveFocus(); return }
        if (sessionIndex < 0 || sessionIndex >= choices.count) return
        busy = true
        errorMessage.text = "Connecting…"
        sddm.login(name.text.trim(), password.text, sessionIndex)
    }

    TextConstants { id: textConstants }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            revealWallpaper.start()
            errorMessage.color = container.accent
            errorMessage.text = textConstants.loginSucceeded
        }

        function onLoginFailed() {
            busy = false
            password.forceActiveFocus()
            password.text = ""
            errorMessage.color = "#ff7182"
            errorMessage.text = textConstants.loginFailed
        }
        function onInformationMessage(message) {
            errorMessage.color = "#ff7182"
            errorMessage.text = message
        }
    }

    Background {
        anchors.fill: parent
        source: Qt.resolvedUrl(container.district+".png")
        fillMode: Image.PreserveAspectCrop
        onStatusChanged: {
            if (status == Image.Error && source != config.defaultBackground) {
                source = config.defaultBackground
            }
        }
    }

    Rectangle {
        id: loginControls
        NumberAnimation { id: revealWallpaper; target: loginControls; property: "opacity"; from: 1; to: 0; duration: 440; easing.type: Easing.InOutCubic }
        anchors.fill: parent
        color: "transparent"
        //visible: primaryScreen

        Clock {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: parent.height*.045

            color: container.accent
            timeFont.family: "JetBrainsMono Nerd Font Mono"
        }

        Rectangle {
            id: rectangle
            anchors.centerIn: parent
            width: Math.min(container.width - 18, 418)
            height: Math.max(320, mainColumn.implicitHeight + 50)

            color: "#f5090e19"
            border.color: container.hot
            border.width: 2
            radius: 3
            Rectangle { anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter; width: 110; height: 4; color: container.accent }

            Column {
                id: mainColumn
                width: parent.width - 42
                anchors.centerIn: parent
                spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    color: container.hot
                    verticalAlignment: Text.AlignVCenter
                    height: implicitHeight
                    width: parent.width
                    text: "NC  //  " + sddm.hostName.toUpperCase()
                    wrapMode: Text.WordWrap
                    font.pixelSize: 24
                    elide: Text.ElideRight
                    horizontalAlignment: Text.AlignHCenter
                }

                Column {
                    width: parent.width
                    spacing: 4
                    Text {
                        id: lblName
                        color: container.soft
                        width: parent.width
                        text: textConstants.userName
                        font.bold: true
                        font.pixelSize: 12
                    }

                    TextBox {
                        id: name
                        color: "#141f31"; textColor: "#e5f6ff"; borderColor: "#48516a"; focusColor: container.accent; hoverColor: container.hot
                        width: parent.width; height: 30
                        text: userModel.lastUser
                        font.pixelSize: 14

                        KeyNavigation.backtab: rebootButton; KeyNavigation.tab: password

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                container.submit()
                                event.accepted = true
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing : 4
                    Text {
                        id: lblPassword
                        color: container.soft
                        width: parent.width
                        text: textConstants.password
                        font.bold: true
                        font.pixelSize: 12
                    }

                    PasswordBox {
                        id: password; objectName: "pw"
                        color: "#141f31"; textColor: "#e5f6ff"; borderColor: "#48516a"; focusColor: container.accent; hoverColor: container.hot
                        width: parent.width; height: 30
                        font.pixelSize: 14

                        KeyNavigation.backtab: name; KeyNavigation.tab: session

                        Keys.onPressed: function(event) {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                container.submit()
                                event.accepted = true
                            }
                        }
                    }
                }

                Row {
                    width: parent.width
                    Text {
                        width: parent.width - 100
                        color: container.soft; font.pixelSize: 12; font.bold: true
                        text: textConstants.session
                    }
                    Text {
                        id: layoutBox
                        width: 100; horizontalAlignment: Text.AlignRight
                        color: activeFocus ? container.hot : container.accent
                        text: keyboard.layouts.length ? "KB  /  " + keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : ""
                        function cycle() {
                            if (keyboard.layouts.length > 1) keyboard.currentLayout = (keyboard.currentLayout+1) % keyboard.layouts.length
                            password.forceActiveFocus()
                        }
                        MouseArea { anchors.fill: parent; onClicked: layoutBox.cycle() }
                        Keys.onSpacePressed: cycle()
                        Keys.onReturnPressed: container.submit()
                        Keys.onEnterPressed: container.submit()
                        KeyNavigation.backtab: session; KeyNavigation.tab: loginButton
                    }
                }
                Column {
                    id: session
                    width: parent.width
                    spacing: 3
                    KeyNavigation.backtab: password; KeyNavigation.tab: layoutBox
                    Keys.onUpPressed: container.stepSession(-1)
                    Keys.onDownPressed: container.stepSession(1)
                    Keys.onReturnPressed: container.submit()
                    Keys.onEnterPressed: container.submit()
                    Repeater {
                        id: choices
                        model: sessionModel
                        delegate: Rectangle {
                            objectName: "option" + index
                            width: session.width; height: 30
                            property bool available: model.name !== "Hyprland" || choices.count === 1
                            visible: available
                            property string label: model.name === "Hyprland (uwsm-managed)" ? "MoonWare v1   /   Original" : model.name === "MoonWare v2 (Hyprland)" ? "MoonWare v2   /   Lightweight" : model.name
                            property bool chosen: container.sessionIndex === index
                            color: chosen ? container.accent : (hit.containsMouse ? "#253650" : "#141f31")
                            border.color: session.activeFocus && chosen ? container.hot : (chosen ? container.accent : "#34445c")
                            border.width: 2
                            Text {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8
                                verticalAlignment: Text.AlignVCenter
                                font.pixelSize: 14; font.bold: parent.chosen
                                color: parent.chosen ? "#090e19" : "#e5f6ff"
                                text: (parent.chosen ? "●   " : "○   ") + parent.label
                                elide: Text.ElideRight
                            }
                            MouseArea {
                                id: hit; anchors.fill: parent; hoverEnabled: true
                                onClicked: container.selectSession(index)
                            }
                        }
                    }
                }

                Column {
                    width: parent.width
                    Text {
                        id: errorMessage
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                        color: container.soft
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: textConstants.prompt
                        font.pixelSize: 13
                    }
                }

                Row {
                    spacing: 4
                    anchors.horizontalCenter: parent.horizontalCenter
                    property int btnWidth: Math.max(loginButton.implicitWidth,
                                                    shutdownButton.implicitWidth,
                                                    rebootButton.implicitWidth, 80) + 8
                    Button {
                        id: loginButton; objectName: "login"
                        color: "#1b2a3d"; activeColor: Qt.darker(container.hot,2); pressedColor: Qt.darker(container.hot,3.2); textColor: "#ffffff"
                        text: textConstants.login
                        width: parent.btnWidth

                        onClicked: container.submit()

                        KeyNavigation.backtab: layoutBox; KeyNavigation.tab: shutdownButton
                    }

                    Button {
                        id: shutdownButton
                        color: "#1b2a3d"; activeColor: Qt.darker(container.hot,2); pressedColor: Qt.darker(container.hot,3.2); textColor: "#ffffff"
                        text: textConstants.shutdown
                        width: parent.btnWidth

                        onClicked: sddm.powerOff()

                        KeyNavigation.backtab: loginButton; KeyNavigation.tab: rebootButton
                    }

                    Button {
                        id: rebootButton
                        color: "#1b2a3d"; activeColor: Qt.darker(container.hot,2); pressedColor: Qt.darker(container.hot,3.2); textColor: "#ffffff"
                        text: textConstants.reboot
                        width: parent.btnWidth

                        onClicked: sddm.reboot()

                        KeyNavigation.backtab: shutdownButton; KeyNavigation.tab: name
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        if (choices.count && (!choices.itemAt(sessionIndex) || !choices.itemAt(sessionIndex).available)) {
            sessionIndex = -1
            stepSession(1)
        }
        if (name.text == "")
            name.focus = true
        else
            password.forceActiveFocus()
    }
}
