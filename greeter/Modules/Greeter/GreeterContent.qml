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
        z: root.editing ? 2 : 0
        anchors.fill: parent
        visible: root.primary
        opacity: root.p
        editing: root.editing
        onHoldToEdit: root.startEditing()
    }

    readonly property real unit: Math.min(width / 1344, height / 756)
    readonly property color ink: "#ffece6"
    readonly property color muted: "#ccffede7"
    readonly property string protocol: Greeter.session?.type === "x11" ? "X11" : "Wayland"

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
            width: 380
            height: 165
            opacity: root.chromeAnim
            readonly property real travelX: Math.max(1, parent.width - width - 48)
            readonly property real travelY: Math.max(1, parent.height - height - 94)
            readonly property point position: {
                let x = 24 + travelX * GreeterWidgets.clockX
                const y = 24 + travelY * GreeterWidgets.clockY
                if (root.primary && Math.abs(x + width / 2 - parent.width / 2) < (width + card.width) / 2 + 12)
                    x = x < travelX / 2 + 24 ? 24 : 24 + travelX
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
                height: 100
                text: Time.hours + ":" + Time.minutes
                font.pixelSize: 94
                font.weight: GreeterWidgets.clockStyle === "Thin" ? Font.Light : Font.Bold
                font.letterSpacing: -3
                color: root.ink
            }
            Rectangle {
                x: 4
                y: 105
                width: dateRow.width + 22
                height: 30
                radius: 15
                color: "#20ffffff"
                border.color: "#30ffffff"
                Row {
                    id: dateRow
                    anchors.centerIn: parent
                    spacing: 6
                    FText { text: Qt.formatDate(Time.now, "dddd, MMM d") + (Weather.ready ? " •" : ""); color: root.ink; font.pixelSize: 13; font.weight: Font.Medium }
                    FIcon { visible: Weather.ready; icon: Weather.icon; color: "#a2bcff"; size: 16 }
                    FText {
                        visible: Weather.ready
                        text: Math.round(Weather.temp) + Weather.unit + " " + Weather.description
                        width: Math.min(implicitWidth, 170)
                        elide: Text.ElideRight
                        color: root.ink
                        font.pixelSize: 13
                    }
                }
            }
            Rectangle {
                x: 4
                y: 143
                width: platform.width + 17
                height: 21
                radius: 11
                color: "#20ffffff"
                border.color: "#30ffffff"
                FText {
                    id: platform
                    anchors.centerIn: parent
                    text: "greetd • " + root.protocol + " session"
                    font.pixelSize: 10
                    color: root.ink
                }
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
        GreeterStatus { id: status; opacity: root.chromeAnim; anchors.right: parent.right; anchors.rightMargin: 28; y: 28 }
        GreeterMedia {
            enabled: !root.editing
            opacity: root.chromeAnim
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 28
            anchors.bottomMargin: 60
            visible: root.primary && player !== null
        }

        Rectangle {
            id: card
            visible: root.primary
            enabled: !root.editing
            opacity: root.chromeAnim
            width: 436
            height: 545
            anchors.centerIn: parent
            radius: 23
            color: status.highContrast ? "#221921" : "#84302630"
            border.color: "#42fff4ef"
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 63 - width / 2
                    width: 48 + 11 * index
                    height: width
                    radius: width / 2
                    color: index === 0 ? "#12ffffff" : "transparent"
                    border.color: "#ffb6a1"
                    opacity: 0.36 - index * 0.12
                }
            }
            FIcon { anchors.horizontalCenter: parent.horizontalCenter; y: 49; icon: "lock_open"; size: 27; color: "#ffc5ae" }
            FText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 109
                text: "Welcome back"
                font.pixelSize: 28
                font.weight: Font.Bold
                color: root.ink
            }
            FText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 147
                text: Greeter.manualUser ? "Enter username and password to unlock" : "Select session & enter password to unlock"
                font.pixelSize: 11
                color: root.muted
            }
            AccountStrip {
                x: 28
                y: 186
                width: 380
                height: 136
                visible: !Greeter.manualUser
                onOpenMenu: root.toggleMenu("users")
                onSelected: root.returnToPassword()
            }
            Rectangle {
                visible: Greeter.manualUser
                x: 28
                y: 239
                width: 380
                height: 42
                radius: 21
                color: "#20ffffff"
                border.color: nameInput.activeFocus ? "#ee947d" : "#40ffffff"
                TextInput {
                    id: nameInput
                    cursorDelegate: root.caret
                    anchors.fill: parent
                    anchors.leftMargin: 24
                    anchors.rightMargin: 24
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

            SessionStrip {
                visible: Greeter.sessions.length > 0 && GreeterConfig.sessionPicker
                x: 28
                y: 343
                width: 380
                height: 28
                onOpenMenu: root.toggleMenu("sessions")
                onSelected: root.returnToPassword()
            }
            Rectangle {
                id: field
                x: 27
                y: 386
                width: 382
                height: 42
                radius: 21
                color: "#20ffffff"
                border.width: 2
                border.color: Greeter.errorText ? "#ff736c" : input.activeFocus ? "#ed947d" : "#55ffffff"
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -4
                    radius: 25
                    color: "transparent"
                    border.width: 4
                    border.color: "#30ed947d"
                    visible: input.activeFocus
                }
                FIcon { x: 14; anchors.verticalCenter: parent.verticalCenter; icon: "key"; size: 18; color: root.ink }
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
                    anchors.leftMargin: 41
                    anchors.rightMargin: 72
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
                    font.pixelSize: 13
                    color: Greeter.errorText ? "#ffb4aa" : root.muted
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    FIcon {
                        icon: reveal.pressed ? "visibility_off" : "visibility"
                        width: 28; height: 32; size: 18
                        color: root.muted
                        visible: !field.echo
                        MouseArea { id: reveal; anchors.fill: parent; cursorShape: Qt.PointingHandCursor }
                    }
                    FIcon { width: 28; height: 32; icon: "lock"; size: 17; color: root.muted }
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
            Rectangle {
                x: 27
                y: 444
                width: 382
                height: 40
                radius: 20
                color: "#e78670"
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    FText {
                        text: Greeter.authenticating ? "Checking…" : "Unlock Session"
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: "#301713"
                    }
                    FIcon { icon: "arrow_forward"; size: 16; color: "#301713" }
                }
                StateLayer {
                    disabled: Greeter.authenticating
                    onClicked: { root.returnToPassword(); Greeter.submit() }
                }
            }
            Row {
                visible: Greeter.scanning
                anchors.horizontalCenter: parent.horizontalCenter
                y: 495
                spacing: 9
                FIcon { icon: "fingerprint"; size: 24; color: "#ffbaa4" }
                FText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: field.waiting ? "Finishing the fingerprint scan…" : "Or press finger on sensor"
                    color: root.muted
                    font.pixelSize: 10
                }
            }
        }

        Rectangle {
            visible: root.primary
            anchors.bottom: parent.bottom
            width: parent.width
            height: 46
            color: "#66312730"
            border.color: "#21ffffff"
            opacity: root.editing ? 0 : 1
            enabled: !root.editing
            Row {
                anchors.centerIn: parent
                spacing: 9
                GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "bedtime"; label: "Suspend"; onActivated: GreeterPower.suspend() }
                GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "restart_alt"; label: "Reboot"; onActivated: GreeterPower.reboot() }
                GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "power_settings_new"; label: "Power Off"; onActivated: GreeterPower.shutdown() }
                GreeterChip {
                    visible: GreeterConfig.userList
                    interactive: true
                    icon: "swap_horiz"
                    label: "Switch User"
                    onActivated: root.toggleMenu("users")
                }
            }
            FText {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "greetd // flamenco-greeter"
                font.pixelSize: 9
                color: "#aaffede7"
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
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(10, card.y + 336 - height)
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
