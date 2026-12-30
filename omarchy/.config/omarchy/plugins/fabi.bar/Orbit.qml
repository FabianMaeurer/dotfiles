import qs.Commons as Commons
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: orbit
    readonly property color tileFill: Commons.Util.alpha(Commons.Color.foreground, 0.07)
    readonly property color hoverFill: Commons.Util.alpha(Commons.Color.accent, 0.2)
    property var desktop
    property string mode: ""
    property int selection: 0
    readonly property int screenCount: screens.count
    function resetSelection() {
        selection = Math.max(0, screens.model.findIndex(s => s.name === Hyprland.focusedMonitor?.name));
    }
    onModeChanged: if (mode === "controls")
        resetSelection()
    function navigate(event) {
        const key = event.key;
        const n = screenCount;
        const total = n + 6 + actions.count;
        const i = selection;
        const offset = i - n;
        if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            const back = key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier);
            selection = (i + (back ? -1 : 1) + total) % total;
        } else if (key === Qt.Key_Left || key === Qt.Key_Right) {
            const columns = i < n ? 2 : 3;
            const col = (i < n ? i : offset) % columns;
            const count = i < n ? Math.min(2, n - i + col) : Math.min(columns, total - i + col);
            selection = i - col + (col + (key === Qt.Key_Left ? -1 : 1) + count) % count;
        } else if (key === Qt.Key_Down) {
            if (i < n)
                selection = i + 2 < n ? i + 2 : (i % 2 && i + 1 < n ? i + 1 : n);
            else if (i + 3 < total)
                selection = i + 3;
            else
                selection = Math.min(n - 1, offset % 3);
        } else if (key === Qt.Key_Up) {
            if (i < n)
                selection = i >= 2 ? i - 2 : n + 9 + i;
            else if (offset >= 3)
                selection = i - 3;
            else
                selection = Math.min(n - 1, 2 * Math.floor((n - 1) / 2) + Math.min(offset, 1));
        } else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) {
            if (!event.isAutoRepeat) {
                if (i < n)
                    screens.itemAt(i)?.choose();
                else if (offset < 6)
                    levels.itemAt(Math.floor(offset / 3))?.choose(offset % 3);
                else
                    actions.itemAt(offset - 6)?.chosen();
            }
        } else
            return;
        event.accepted = true;
    }
    component FocusRing: Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        radius: parent.radius + 4
        color: "transparent"
        border.width: 2
        border.color: Commons.Color.accent
        visible: orbit.selection === parent.navIndex
    }
    function toggle(which) {
        mode = mode === which ? "" : which;
        if (mode === "overview") {
            selectScreen(Math.max(0, outputs.indexOf(Hyprland.focusedMonitor)));
            Hyprland.refreshToplevels();
        }
    }
    readonly property var outputs: Hyprland.monitors.values.slice().sort((a, b) => a.x - b.x || a.y - b.y)
    property int selectedScreen: 0
    property int selectedSlot: 0
    function selectScreen(i) {
        if (!outputs.length)
            return;
        selectedScreen = (i + outputs.length) % outputs.length;
        selectedSlot = ((outputs[selectedScreen].activeWorkspace?.id || 1) - 1) % 10;
    }
    function overviewKey(event) {
        let k = event.key;
        if (k === Qt.Key_Tab || k === Qt.Key_Backtab)
            selectScreen(selectedScreen + (k === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1));
        else if (k === Qt.Key_Right || k === Qt.Key_Left)
            selectedSlot = (selectedSlot + (k === Qt.Key_Right ? 1 : 9)) % 10;
        else if (k === Qt.Key_Up || k === Qt.Key_Down)
            selectedSlot = (selectedSlot + 5) % 10;
        else if (k >= Qt.Key_0 && k <= Qt.Key_9)
            go(selectedScreen, (k - Qt.Key_0 || 10) - 1);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
            go(selectedScreen, selectedSlot);
        else
            return;
        event.accepted = true;
    }
    function base(monitor) {
        return 10 * Math.floor(((monitor?.activeWorkspace?.id || 1) - 1) / 10);
    }
    function go(i, slot) {
        let m = outputs[i];
        if (!m || !/^[a-zA-Z0-9._-]+$/.test(m.name))
            return;
        let n = base(m) + slot + 1;
        mode = "";
        Quickshell.execDetached(["hyprctl", "--batch", "dispatch hl.dsp.focus({monitor=" + JSON.stringify(m.name) + "}); dispatch hl.dsp.focus({workspace=" + n + "})"]);
    }
    onOutputsChanged: if (mode === "overview")
        selectScreen(Math.max(0, outputs.indexOf(Hyprland.focusedMonitor)))
    IpcHandler {
        target: "fabiOrbit"
        function overview(): void {
            orbit.toggle("overview");
        }
        function controls(): void {
            orbit.toggle("controls");
        }
        function close(): void {
            orbit.mode = "";
        }
    }
    component Label: Text {
        color: Commons.Color.foreground
        font.family: "sans-serif"
        font.pixelSize: 15
        elide: Text.ElideRight
    }
    component Tile: Rectangle {
        required property int navIndex
        FocusRing {}
        property string caption
        signal chosen
        color: pointer.containsMouse ? orbit.hoverFill : orbit.tileFill
        radius: 14
        height: 48
        width: 155
        Label {
            anchors.centerIn: parent
            text: parent.caption
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.chosen()
        }
    }
    PanelWindow {
        id: popup
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) || Quickshell.screens[0]
        visible: orbit.mode !== ""
        color: "transparent"
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        WlrLayershell.namespace: "fabi-orbit"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        exclusionMode: ExclusionMode.Ignore
        Rectangle {
            anchors.fill: parent
            color: Commons.Util.alpha(Commons.Color.background, 0.67)
            focus: true
            Keys.priority: Keys.BeforeItem
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape)
                    orbit.mode = "";
                else if (orbit.mode === "controls")
                    orbit.navigate(event);
                else if (orbit.mode === "overview")
                    orbit.overviewKey(event);
            }
            MouseArea {
                anchors.fill: parent
                onClicked: orbit.mode = ""
            }
            Rectangle {
                id: plate
                property bool gridMode: orbit.mode === "overview"
                anchors.centerIn: parent
                width: gridMode ? 1140 : 548
                height: gridMode ? 78 + orbit.outputs.length * 396 : 360 + displays.implicitHeight + 12
                scale: Math.min(1, (popup.width - 36) / width, (popup.height - 36) / height) * appear
                property real appear: popup.visible ? 1 : 0.88
                Behavior on appear {
                    NumberAnimation {
                        duration: 245
                        easing.type: Easing.OutCubic
                    }
                }
                radius: 28
                color: Commons.Util.alpha(Commons.Color.background, 0.97)
                border.color: Commons.Util.alpha(Commons.Color.accent, 0.4)
                MouseArea {
                    anchors.fill: parent
                }
                Label {
                    x: 28
                    y: 20
                    font.pixelSize: 25
                    color: Commons.Color.accent
                    text: plate.gridMode ? "Workspaces" : "Control center"
                }
                Label {
                    anchors.right: parent.right
                    anchors.rightMargin: 30
                    y: 29
                    color: Commons.Util.alpha(Commons.Color.foreground, 0.8)
                    text: plate.gridMode ? "Tab   Display      ·      1–9 / 0   Workspace      ·      Arrows + Enter      ·      Esc" : "↑ ↓ ← →    ·    Enter    ·    Esc"
                }
                Column {
                    visible: plate.gridMode
                    x: 26
                    y: 65
                    Repeater {
                        model: plate.gridMode ? orbit.outputs : []
                        Item {
                            id: bank
                            required property int index
                            required property var modelData
                            width: 1088
                            height: 396
                            Label {
                                color: bank.index === orbit.selectedScreen ? Commons.Color.accent : Commons.Util.alpha(Commons.Color.foreground, 0.8)
                                text: (bank.modelData.name.startsWith("eDP") ? "Laptop" : bank.modelData.name) + "    ·    " + bank.modelData.width + " × " + bank.modelData.height + (bank.index === orbit.selectedScreen ? "     /     Selected" : "")
                                font.bold: true
                            }
                            Grid {
                                y: 30
                                columns: 5
                                spacing: 12
                                Repeater {
                                    model: plate.gridMode ? 10 : 0
                                    Rectangle {
                                        id: cell
                                        required property int index
                                        property int num: orbit.base(bank.modelData) + index + 1
                                        property bool current: bank.modelData.activeWorkspace?.id === num
                                        readonly property int navIndex: -1
                                        FocusRing {
                                            visible: bank.index === orbit.selectedScreen && cell.index === orbit.selectedSlot
                                        }
                                        width: 208
                                        height: 164
                                        radius: 15
                                        color: hover.containsMouse ? orbit.hoverFill : orbit.tileFill
                                        border.width: current ? 2 : 1
                                        border.color: current ? Commons.Color.accent : Commons.Util.alpha(Commons.Color.foreground, 0.25)
                                        scale: hover.containsMouse ? 1.035 : 1
                                        Behavior on scale {
                                            NumberAnimation {
                                                duration: 145
                                            }
                                        }
                                        Label {
                                            x: 14
                                            y: 10
                                            text: (cell.index + 1).toString().padStart(2, "0")
                                            color: cell.current ? Commons.Color.accent : Commons.Color.foreground
                                            font.bold: true
                                        }
                                        Label {
                                            x: 52
                                            y: 11
                                            width: 142
                                            horizontalAlignment: Text.AlignRight
                                            font.pixelSize: 12
                                            text: wins.count === 0 ? "Empty" : wins.count === 1 ? "1 window" : wins.count + " windows"
                                        }
                                        Item {
                                            x: 9
                                            y: 41
                                            width: 190
                                            height: 110
                                            clip: true
                                            Repeater {
                                                id: wins
                                                model: popup.visible ? Hyprland.toplevels.values.filter(t => t.workspace?.id === cell.num) : []
                                                Rectangle {
                                                    id: win
                                                    required property var modelData
                                                    property var info: modelData?.lastIpcObject || ({})
                                                    property var output: Quickshell.screens.find(s => s.name === win.modelData?.monitor?.name) || popup.screen
                                                    x: Math.max(0, ((info.at?.[0] || 0) - output.x) * 190 / output.width)
                                                    y: Math.max(0, ((info.at?.[1] || 0) - output.y) * 110 / output.height)
                                                    width: Math.max(16, (info.size?.[0] || output.width) * 190 / output.width)
                                                    height: Math.max(14, (info.size?.[1] || output.height) * 110 / output.height)
                                                    radius: 4
                                                    color: Commons.Util.alpha(Commons.Color.foreground, 0.22)
                                                    Label {
                                                        anchors.centerIn: parent
                                                        width: parent.width - 6
                                                        horizontalAlignment: Text.AlignHCenter
                                                        font.pixelSize: 11
                                                        text: win.info["class"] || ""
                                                    }
                                                    ScreencopyView {
                                                        anchors.fill: parent
                                                        captureSource: win.modelData?.wayland || null
                                                        paintCursor: false
                                                    }
                                                }
                                            }
                                        }
                                        MouseArea {
                                            id: hover
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: orbit.go(bank.index, cell.index)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Column {
                    x: 28
                    y: 76
                    spacing: 12
                    visible: !plate.gridMode
                    Grid {
                        id: displays
                        columns: 2
                        spacing: 12
                        Repeater {
                            id: screens
                            onModelChanged: if (orbit.mode === "controls")
                                Qt.callLater(orbit.resetSelection)
                            model: Quickshell.screens.slice().sort((a, b) => a.x - b.x || a.y - b.y)
                            Rectangle {
                                id: display
                                required property int index
                                readonly property int navIndex: index
                                FocusRing {}
                                function choose() {
                                    let name = display.modelData.name;
                                    orbit.mode = "";
                                    Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({monitor=" + JSON.stringify(name) + "})"]);
                                }
                                required property var modelData
                                readonly property bool current: Hyprland.focusedMonitor?.name === modelData.name
                                readonly property bool laptop: modelData.name.startsWith("eDP")
                                readonly property var monitor: Hyprland.monitors.values.find(m => m.name === display.modelData.name)
                                width: Quickshell.screens.length === 1 ? 492 : 240
                                height: 78
                                radius: 15
                                color: pick.containsMouse ? orbit.hoverFill : current ? Commons.Util.alpha(Commons.Color.accent, 0.12) : orbit.tileFill
                                border.color: current ? Commons.Color.accent : Commons.Util.alpha(Commons.Color.foreground, 0.25)
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: 14
                                    width: 48
                                    height: Math.min(36, Math.round(width * display.modelData.height / display.modelData.width))
                                    radius: 4
                                    color: Commons.Color.background
                                    border.width: 2
                                    border.color: display.current ? Commons.Color.accent : Commons.Util.alpha(Commons.Color.foreground, 0.8)
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: parent.height + 3
                                        width: display.laptop ? 52 : 20
                                        height: 2
                                        radius: 1
                                        color: parent.border.color
                                    }
                                }
                                Column {
                                    x: 78
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5
                                    Label {
                                        width: display.width - 86
                                        text: (display.laptop ? "Laptop" : display.modelData.name) + (display.current ? "  •  Active" : "")
                                        color: display.current ? Commons.Color.accent : Commons.Color.foreground
                                    }
                                    Label {
                                        font.pixelSize: 13
                                        color: Commons.Util.alpha(Commons.Color.foreground, 0.8)
                                        text: display.monitor ? display.monitor.width + " × " + display.monitor.height : display.modelData.name
                                    }
                                }
                                MouseArea {
                                    id: pick
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: display.choose()
                                }
                            }
                        }
                    }
                    Repeater {
                        id: levels
                        model: 2
                        Row {
                            id: line
                            function choose(col) {
                                if (col === 0)
                                    mainButton.chosen();
                                else
                                    adjustments.itemAt(col - 1).chosen();
                            }
                            required property int index
                            spacing: 10
                            Tile {
                                id: mainButton
                                navIndex: orbit.screenCount + line.index * 3
                                width: 372
                                caption: line.index ? "Brightness    " + (orbit.desktop?.stats[3] || 0) + "%" : "Volume    " + (orbit.desktop?.sink?.audio?.muted ? "Muted" : Math.round((orbit.desktop?.sink?.audio?.volume || 0) * 100) + "%")
                                onChosen: {
                                    if (line.index) {
                                        orbit.mode = "";
                                        orbit.desktop.panel("monitor");
                                    } else
                                        Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
                                }
                            }
                            Repeater {
                                id: adjustments
                                model: 2
                                Tile {
                                    navIndex: orbit.screenCount + line.index * 3 + 1 + index
                                    required property int index
                                    width: 50
                                    caption: index ? "+" : "−"
                                    onChosen: Quickshell.execDetached(line.index ? ["brightnessctl", "-d", "intel_backlight", "-n", "2", "set", index ? "+5%" : "5%-"] : ["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", index ? "5%+" : "5%-"])
                                }
                            }
                        }
                    }
                    Grid {
                        columns: 3
                        spacing: 12
                        Repeater {
                            id: actions
                            model: ["Network", "Bluetooth", "Audio", "Power", "Workspaces"]
                            Tile {
                                required property string modelData
                                required property int index
                                navIndex: orbit.screenCount + 6 + index
                                caption: modelData
                                onChosen: {
                                    if (modelData === "Workspaces")
                                        orbit.toggle("overview");
                                    else {
                                        orbit.mode = "";
                                        orbit.desktop.panel(modelData.toLowerCase());
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
