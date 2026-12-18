import QtQuick
import QtQuick.Layouts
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
    readonly property color ink: Theme.text
    readonly property color muted: Theme.textDim

    Item {
        width: root.width / (root.unit || 1)
        height: root.height / (root.unit || 1)
        anchors.centerIn: parent
        scale: root.unit
        opacity: root.p

        Item {
            id: clock
            width: 448
            height: 192
            // The time's optical center is 122 px below the top of the date.
            readonly property real travelX: Math.max(1, parent.width - width - 48)
            readonly property real travelY: Math.max(1, parent.height - 292)
            readonly property point position: {
                const x = 24 + travelX * GreeterWidgets.clockX
                const y = 24 + travelY * GreeterWidgets.clockY
                const center = parent.width / 2
                const top = parent.height / 2 + 94
                if (!root.primary || y + height <= top - 12 || y >= top + card.height + 12
                        || Math.abs(x + width / 2 - center) >= (width + card.width) / 2 + 12)
                    return Qt.point(x, y)
                return Qt.point(x, top - height - 12)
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
            MaterialClock {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 71
                visible: GreeterWidgets.clockStyle === "Rounded"
            }
            FText {
                visible: GreeterWidgets.clockStyle !== "Rounded"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 122 - height / 2
                text: Time.hours + ":" + Time.minutes
                font.pixelSize: 156
                font.weight: GreeterWidgets.clockStyle === "Thin" ? Font.Light
                    : GreeterWidgets.clockStyle === "Bold" ? Font.Bold : Font.Medium
                font.letterSpacing: -5
                color: Theme.text
                style: Text.Raised
                styleColor: "#60000000"
            }
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: dateRow.width
                height: 42
                Row {
                    id: dateRow
                    anchors.centerIn: parent
                    spacing: 6
                    FText { text: Qt.formatDate(Time.now, "dddd, MMMM d") + (Weather.ready ? " •" : ""); color: root.ink; font.pixelSize: 19; font.weight: Font.Medium }
                    FIcon { visible: Weather.ready; icon: Weather.icon; color: Theme.accent; size: 22 }
                    FText {
                        visible: Weather.ready
                        text: Math.round(Weather.temp) + Weather.unit + " " + Weather.description
                        width: Math.min(implicitWidth, 170)
                        elide: Text.ElideRight
                        color: root.ink
                        font.pixelSize: 16
                    }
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
        GreeterStatus { opacity: root.chromeAnim; anchors.right: parent.right; anchors.rightMargin: 28; y: 28 }
        GreeterMedia {
            enabled: !root.editing
            opacity: root.chromeAnim
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 28
            visible: root.primary && player !== null
        }
    }

    Item {
        id: card
        visible: root.primary
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height / 2 + 94 * root.unit
        transformOrigin: Item.Top
        width: 384
        height: form.implicitHeight
        scale: root.unit
        opacity: root.p * root.chromeAnim
        enabled: !root.editing
        ColumnLayout {
            id: form
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: username.width + 40
                implicitHeight: 44
                radius: 22
                color: Theme.alpha(Theme.surfaceHigh, 0.92)
                FText {
                    id: username
                    anchors.centerIn: parent
                    text: Greeter.manualUser ? "Other user" : Greeter.username
                    width: Math.min(implicitWidth, 320)
                    elide: Text.ElideRight
                    font.pixelSize: 18
                    font.weight: Font.Medium
                }
                StateLayer {
                    disabled: !GreeterConfig.userList
                    onClicked: root.menu = root.menu === "users" ? "" : "users"
                }
            }

            // "Other user…": type a username
            Rectangle {
                id: nameField
                visible: Greeter.manualUser
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 384
                Layout.preferredHeight: 60
                radius: 30
                color: Theme.surfaceHigh
                border.width: 2
                border.color: nameInput.activeFocus ? Theme.accent : Theme.surfaceHighest
                Behavior on border.color { CAnim {} }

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
                    font.pixelSize: Theme.fsLg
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
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 384
                Layout.preferredHeight: 60
                radius: 30
                color: Theme.surfaceHigh
                border.width: 2
                border.color: Greeter.errorText ? Theme.error : input.activeFocus ? Theme.accent : Theme.surfaceHighest
                Behavior on border.color { CAnim {} }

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
                    anchors.rightMargin: 112
                    clip: true
                    focus: root.primary
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignLeft
                    color: root.ink
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fsLg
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
                    color: Greeter.errorText ? Theme.error : root.muted
                }

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    FIcon {
                        icon: reveal.pressed ? "visibility_off" : "visibility"
                        width: 48; height: 48; size: 22
                        color: root.muted
                        visible: !field.echo
                        MouseArea { id: reveal; anchors.fill: parent; cursorShape: Qt.PointingHandCursor }
                    }
                    Rectangle {
                        width: 48; height: 48; radius: 24
                        color: Theme.accent
                        FIcon {
                            id: spinner
                            anchors.centerIn: parent
                            icon: Greeter.authenticating ? "progress_activity" : "arrow_forward"
                            color: Theme.onAccent
                            size: 24
                            RotationAnimation on rotation {
                                running: Greeter.authenticating
                                from: 0; to: 360; duration: 800; loops: Animation.Infinite
                                onRunningChanged: if (!running) spinner.rotation = 0
                            }
                        }
                        StateLayer {
                            disabled: Greeter.authenticating
                            onClicked: { root.menu = ""; input.forceActiveFocus(); Greeter.submit() }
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
                Layout.alignment: Qt.AlignHCenter
                visible: Greeter.scanning
                spacing: 8
                FIcon { icon: "fingerprint"; size: 32; color: Theme.text }
                FText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: field.waiting
                    text: "Finishing the fingerprint scan…"
                }
            }
        }
    }

    GreeterMenu {
        visible: root.primary && opacity > 0
        open: root.menu === "users"
        avatars: true
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(12, card.y - height - 12)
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

    Row {
        id: bottom
        visible: root.primary
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.margins: 28 * root.unit
        transformOrigin: Item.BottomLeft
        scale: root.unit
        opacity: root.p * (root.editing ? 0 : 1)
        enabled: !root.editing
        spacing: 10
        GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "bedtime"; label: "Suspend"; onActivated: GreeterPower.suspend() }
        GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "restart_alt"; label: "Reboot"; onActivated: GreeterPower.reboot() }
        GreeterChip { visible: GreeterConfig.powerButtons; interactive: true; icon: "power_settings_new"; label: "Shut Down"; onActivated: GreeterPower.shutdown() }
        GreeterChip {
            id: sessionChip
            action: true
            visible: Greeter.sessions.length > 0 && GreeterConfig.sessionPicker
            interactive: true
            icon: "computer"
            label: Greeter.session ? "Session · " + Greeter.session.name : "Session"
            onActivated: root.menu = root.menu === "sessions" ? "" : "sessions"
        }
    }

    GreeterMenu {
        visible: root.primary && opacity > 0
        open: root.menu === "sessions"
        x: Math.max(Theme.sp4, bottom.x + (sessionChip.x + sessionChip.width / 2) * root.unit - width / 2)
        y: root.height - 76 * root.unit - height - Theme.sp3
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
