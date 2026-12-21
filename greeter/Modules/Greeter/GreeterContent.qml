import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Services
import qs.Widgets

Item {
    id: root

    property bool primary: true
    property string screenName: ""

    // 0 → 1 once the theme is ready, back to 0 while the session starts. Newer
    // shells have a speed per area (Appearance → Motion); the lock's applies here.
    property real p: 0
    readonly property int enterDuration: typeof Theme.durA === "function" ? Theme.durA("lock", 650) : Theme.durXl
    Behavior on p { Anim { duration: root.enterDuration; easing.bezierCurve: Theme.curves.emphasized } }

    // the shell's themed text caret (Appearance → Text cursor), when it has one
    readonly property Component caret: Greeter.caret

    // With "colors from wallpaper", give matugen a moment so the screen
    // doesn't flash the fallback palette first.
    property bool waited: false
    Timer { running: true; interval: 1500; onTriggered: root.waited = true }
    readonly property bool themeReady: Settings.ready && (Settings.data.appearance.palette !== "wallpaper" || ColorGen.available || waited)
    onThemeReadyChanged: if (themeReady) p = 1
    Component.onCompleted: if (themeReady) p = 1

    Connections {
        target: Greeter
        function onUnlockingChanged() {
            if (Greeter.unlocking)
                root.p = 0;
        }
    }

    property string menu: ""   // "" | "users" | "sessions"

    // ── widget editing: press and hold the background (or a widget) ──
    property bool editing: false
    // the clock, login card and buttons step back while widgets are edited
    readonly property real chrome: editing ? 0.15 : 1
    property real chromeAnim: chrome
    Behavior on chromeAnim { Anim {} }

    function startEditing() {
        if (!primary || GreeterWidgets.locked || Greeter.unlocking)
            return;
        menu = "";
        editing = true;
        root.forceActiveFocus();
    }

    function stopEditing() {
        if (!editing)
            return;
        editing = false;
        input.forceActiveFocus();
    }

    Keys.onEscapePressed: stopEditing()

    // ── wallpaper: color, picture or live, per screen (GreeterBackdrop) ──
    GreeterBackdrop {
        anchors.fill: parent
        screenName: root.screenName
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.primary
        onClicked: {
            if (root.menu !== "")
                root.menu = "";
            else if (root.editing)
                root.stopEditing();
        }
        // Consume a held release so it cannot dismiss the newly opened editor.
        pressAndHoldInterval: 550
        onPressAndHold: {}
    }

    // grows under the pointer while holding, so it's clear something is about to happen
    Rectangle {
        id: holdRing
        z: 10
        width: 72
        height: 72
        radius: 36
        color: Theme.alpha(Theme.accent, 0.22)
        border.width: 2
        border.color: Theme.accent
        opacity: holdGrow.running ? 1 : 0
        scale: 0
        Behavior on opacity { Anim { duration: Theme.durShort } }
        NumberAnimation {
            id: holdGrow
            target: holdRing
            property: "scale"
            from: 0.2
            to: 1
            duration: 600
            onFinished: if (hold.active) root.startEditing()
            easing.type: Easing.OutCubic
        }
    }

    LoginWidgetLayer {
        sideWidth: (width - card.width * root.unit) / 2
        z: root.editing ? 2 : 0
        anchors.fill: parent
        visible: root.primary
        opacity: root.p
        editing: root.editing
        onHoldToEdit: root.startEditing()
    }

    // Reference canvas is 1344 × 840. Keep the corners pinned on wider screens.
    readonly property real unit: Math.min(width / 1344, height / 840)
    readonly property color ink: "#f0eefb"
    readonly property color muted: status.highContrast ? "#ffffff" : "#afa9c1"
    Shortcut { sequence: "F6"; enabled: root.primary; onActivated: status.highContrast = !status.highContrast }
    function toggleMenu(which) {
        menu = menu === which ? "" : which
    }

    function returnToPassword() {
        menu = ""
        input.forceActiveFocus()
    }

    Rectangle {
        anchors.fill: parent
        color: "#99000000"
        visible: status.highContrast
    }

    Item {
        width: root.width / (root.unit || 1)
        height: root.height / (root.unit || 1)
        anchors.centerIn: parent
        scale: root.unit
        opacity: root.p

        Item {
            id: clock
            width: 440
            height: 190
            readonly property real travelX: Math.max(1, parent.width - width - 48)
            readonly property real travelY: Math.max(1, parent.height - height - 94)
            readonly property point position: {
                const x = 24 + travelX * GreeterWidgets.clockX
                let y = GreeterWidgets.clockY < 0 ? parent.height / 2 - 113 : 24 + travelY * GreeterWidgets.clockY
                if (root.primary && x < card.x + card.width && x + width > card.x && y + height > card.y && y < card.y + card.height)
                    y = card.y - height - 12
                return Qt.point(x, y)
            }
            x: position.x
            y: position.y
            Rectangle {
                anchors.fill: parent
                anchors.margins: -10
                radius: 24
                color: Theme.alpha(Theme.surface, 0.65)
                border.color: Theme.accent
                visible: root.editing
            }
            FText {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 24
                text: I18n.locale.toString(Time.now, "dddd, MMMM d")
                font.pixelSize: 19
                color: root.ink
            }
            FText {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.horizontalCenterOffset: -6
                y: 28
                height: 168
                text: (Time.hours.length < 2 ? "0" : "") + Time.hourMinute
                font.pixelSize: 159
                font.weight: GreeterWidgets.clockStyle === "Thin" ? Font.Light : GreeterWidgets.clockStyle === "Bold" ? Font.Bold : Font.Medium
                font.variableAxes: ({ "wdth": 65, "ROND": GreeterWidgets.clockStyle === "Rounded" ? 100 : 0 })
                font.letterSpacing: -10
                color: root.ink
            }
            MouseArea {
                enabled: root.editing
                anchors.fill: parent
                cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                drag.target: clock
                drag.minimumX: 24
                drag.maximumX: 24 + clock.travelX
                drag.minimumY: 24
                drag.maximumY: 24 + clock.travelY
                onReleased: {
                    GreeterWidgets.moveClock((clock.x - 24) / clock.travelX, (clock.y - 24) / clock.travelY)
                    clock.x = Qt.binding(() => clock.position.x)
                    clock.y = Qt.binding(() => clock.position.y)
                }
            }
        }
        GreeterStatus { id: status; enabled: root.primary && !root.editing; opacity: root.chromeAnim; anchors.right: parent.right; anchors.rightMargin: 28; y: 28 }
        GreeterMedia {
            enabled: !root.editing
            opacity: root.chromeAnim
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 28
            visible: root.primary && player !== null
        }

        Rectangle {
            id: card
            visible: root.primary
            enabled: !root.editing
            opacity: root.chromeAnim
            width: 384
            height: 118
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + 92
            color: "transparent"
            Rectangle {
                visible: !Greeter.manualUser
                anchors.horizontalCenter: parent.horizontalCenter
                width: account.width + 42
                height: 46
                radius: 23
                color: "#e6191622"
                FText {
                    id: account
                    anchors.centerIn: parent
                    width: Math.min(330, implicitWidth)
                    elide: Text.ElideRight
                    text: Greeter.username || "Select user"
                    font.pixelSize: 18
                    color: root.ink
                }
                StateLayer {
                    disabled: !GreeterConfig.userList
                    onClicked: root.toggleMenu("users")
                }
            }
            Rectangle {
                visible: Greeter.manualUser
                anchors.horizontalCenter: parent.horizontalCenter
                width: 312
                height: 46
                radius: 23
                color: "#191622"
                border.color: nameInput.activeFocus ? "#c8b8ff" : "#40ffffff"
                GreeterIcon {
                    visible: GreeterConfig.userList
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46; height: 46
                    icon: "group"
                    color: root.ink
                    MouseArea { anchors.fill: parent; onClicked: root.toggleMenu("users") }
                }
                TextInput {
                    id: nameInput
                    cursorDelegate: root.caret
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 48
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignLeft
                    clip: true
                    color: root.ink
                    selectionColor: Theme.accent
                    selectedTextColor: Theme.onAccent
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    text: Greeter.manualName
                    onTextEdited: Greeter.manualName = text
                    onAccepted: {
                        input.forceActiveFocus();
                        Greeter.listen();
                    }
                    KeyNavigation.tab: input
                    Keys.onEscapePressed: Greeter.selectUser(Math.max(0, Greeter.userIndex))
                }
                FText {
                    anchors.left: nameInput.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: nameInput.text === ""
                    text: "Username"
                    color: root.muted
                }
            }
            Rectangle {
                id: field
                y: 58
                width: parent.width
                height: 60
                radius: 30
                color: "#191622"
                border.width: 2
                border.color: Greeter.errorText ? "#ff736c" : "#c8b8ff"
                readonly property bool echo: Greeter.promptText !== "" && Greeter.promptEcho
                // a password was entered mid-scan and goes in when the round ends
                readonly property bool waiting: Greeter.scanning && Greeter.authenticating

                // shake on failure
                transform: Translate { id: shake }
                SequentialAnimation {
                    id: shakeAnim
                    loops: 1
                    NumberAnimation { target: shake; property: "x"; to: -16; duration: 50 }
                    NumberAnimation { target: shake; property: "x"; to: 14; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: -10; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: 6; duration: 70 }
                    NumberAnimation { target: shake; property: "x"; to: 0; duration: 70 }
                }
                Connections {
                    target: Greeter
                    function onShakeCountChanged() { shakeAnim.restart(); }
                    function onBufferChanged() {
                        if (input.text !== Greeter.buffer)
                            input.text = Greeter.buffer;
                    }
                    function onManualUserChanged() {
                        if (Greeter.manualUser)
                            nameInput.forceActiveFocus();
                        else
                            input.forceActiveFocus();
                    }
                }

                TextInput {
                    id: input
                    opacity: reveal.pressed && !field.echo ? 0 : 1
                    cursorDelegate: root.caret
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 110
                    clip: true
                    focus: root.primary
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignLeft
                    color: root.ink
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    echoMode: field.echo ? TextInput.Normal : TextInput.Password
                    passwordCharacter: "•"
                    passwordMaskDelay: 0
                    onTextEdited: {
                        Greeter.buffer = text;
                        if (Greeter.errorText && !Greeter.authenticating)
                            Greeter.errorText = "";
                    }
                    onAccepted: {
                        root.menu = "";
                        Greeter.submit();
                    }
                    KeyNavigation.backtab: nameInput
                    Keys.onEscapePressed: {
                        if (root.menu !== "")
                            root.menu = "";
                        else
                            Greeter.reset();
                    }
                    Component.onCompleted: if (root.primary) forceActiveFocus()
                }

                FText {
                    anchors.left: input.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: input.width
                    elide: Text.ElideRight
                    visible: Greeter.buffer.length === 0
                    text: Greeter.authenticating ? "Checking…" : Greeter.errorText || Greeter.promptText || (Greeter.ready ? "Password" : "Loading…")
                    font.pixelSize: 14
                    color: Greeter.errorText ? "#ffb4aa" : root.muted
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    GreeterIcon {
                        icon: reveal.pressed ? "visibility_off" : "visibility"
                        width: 48; height: 48; size: 22
                        color: root.muted
                        visible: !field.echo
                        MouseArea { id: reveal; anchors.fill: parent; cursorShape: Qt.PointingHandCursor }
                    }
                    Rectangle {
                        width: 48; height: 48; radius: 24
                        color: "#c8b8ff"
                        GreeterIcon { anchors.centerIn: parent; icon: "chevron_right"; size: 32; color: "black" }
                        StateLayer {
                            disabled: Greeter.authenticating
                            onClicked: { root.returnToPassword(); Greeter.submit() }
                        }
                    }
                }
                FText {
                    anchors.fill: input
                    visible: reveal.pressed && !field.echo
                    text: visible ? input.text : ""
                    clip: true
                    color: root.ink
                    font.pixelSize: input.font.pixelSize
                }
            }
            Row {
                visible: Greeter.scanning
                anchors.horizontalCenter: parent.horizontalCenter
                y: 124
                spacing: 9
                GreeterIcon { icon: "fingerprint"; size: 24; color: "#d6baff" }
                FText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: field.waiting ? "Finishing the fingerprint scan…" : "Or press finger on sensor"
                    color: root.ink
                    font.pixelSize: 13
                }
            }
        }

        Row {
            visible: root.primary
            anchors.bottom: parent.bottom
            anchors.margins: 28
            anchors.left: parent.left
            opacity: root.editing ? 0 : 1
            enabled: !root.editing
            spacing: 10
            GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "bedtime"; label: "Suspend"; onActivated: GreeterPower.suspend() }
            GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "restart_alt"; label: "Reboot"; onActivated: GreeterPower.reboot() }
            GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "power_settings_new"; label: "Shut Down"; onActivated: GreeterPower.shutdown() }
            GreeterChip {
                visible: GreeterConfig.sessionPicker && Greeter.sessions.length > 0
                interactive: true
                icon: "desktop_windows"
                label: "Session"
                onActivated: root.toggleMenu("sessions")
            }
        }
        GreeterMenu {
            visible: root.primary && opacity > 0
            open: root.menu === "users"
            avatars: true
            anchors.horizontalCenter: parent.horizontalCenter
            y: (parent.height - height) / 2
            transformOrigin: Item.Bottom
            model: Greeter.users.map((u, i) => ({
                        title: u.name,
                        avatar: Greeter.avatarFor(u),
                        current: !Greeter.manualUser && i === Greeter.userIndex
                    })).concat([{ title: "Other user…", icon: "person_add", current: Greeter.manualUser }])
            onPicked: index => {
                root.menu = "";
                if (index < Greeter.users.length)
                    Greeter.selectUser(index);
                else
                    Greeter.selectManual();
                if (!Greeter.manualUser)
                    input.forceActiveFocus();
            }
        }
        GreeterMenu {
            visible: root.primary && opacity > 0
            open: root.menu === "sessions"
            x: 28
            y: Math.max(10, parent.height - 90 - height)
            transformOrigin: Item.Bottom
            model: Greeter.sessions.map((s, i) => ({
                        title: s.name,
                        subtitle: s.comment,
                        icon: s.type === "x11" ? "tv" : "desktop_windows",
                        current: i === Greeter.sessionIndex
                    }))
            onPicked: index => {
                root.menu = "";
                Greeter.selectSession(index);
                input.forceActiveFocus();
            }
        }
    }

    // PointHandler observes the press without consuming clicks on controls
    // underneath. Entering edit mode disables them before a held release.
    Item {
        anchors.fill: parent
        z: 9
        PointHandler {
            id: hold
            enabled: root.primary && !root.editing && !GreeterWidgets.locked && !Greeter.unlocking
            acceptedButtons: Qt.LeftButton
            onActiveChanged: {
                if (active) {
                    holdRing.x = point.position.x - holdRing.width / 2
                    holdRing.y = point.position.y - holdRing.height / 2
                    holdGrow.restart()
                } else {
                    holdGrow.stop()
                }
            }
            onTranslationChanged: {
                if (Math.hypot(translation.x, translation.y) > Qt.styleHints.startDragDistance)
                    holdGrow.stop()
            }
        }
    }

    LoginWidgetSheet {
        z: 4
        transformOrigin: Item.Bottom
        scale: Math.min(1, (root.width - 24) / implicitWidth, root.height / 600)
        visible: root.primary && opacity > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        open: root.editing
        onDone: root.stopEditing()
    }

    // windowed only: `qs -p … ipc call greeter …` for screenshots and testing
    IpcHandler {
        target: "greeter"
        enabled: Greeter.windowed && root.primary
        function menu(name: string): void { root.menu = name; }
        function type(text: string): void { Greeter.buffer = text; }
        function submit(): void { Greeter.submit(); }
        function reset(): void { Greeter.reset(); }
        // with `preview --fingerprint`: touch the fake reader
        function finger(match: bool): void { Greeter.previewFinger(match); }
        function edit(on: bool): void { on ? root.startEditing() : root.stopEditing(); }
        function addWidget(type: string): void { GreeterWidgets.add(type); }
        // save what's on screen to a PNG; works off-screen too (tools/screenshots.sh)
        function grab(path: string): void { root.grabToImage(r => r.saveToFile(path)); }
    }

    // fade from / to black around the login
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: 1 - root.p
    }
}
