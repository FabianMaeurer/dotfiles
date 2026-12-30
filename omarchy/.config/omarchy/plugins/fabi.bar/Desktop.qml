import qs.Commons as Commons
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

Item {
    id: desk
    Loader {
        source: Qt.resolvedUrl("Orbit.qml")
        onLoaded: item.desktop = desk
    }
    property var bands: []
    Process {
        running: desk.player?.isPlaying === true && desk.sink !== null
        command: ["python", Quickshell.env("HOME") + "/.config/omarchy/plugins/fabi.bar/spectrum.py"]
        stdout: SplitParser {
            onRead: data => desk.bands = JSON.parse(data)
        }
    }
    property var host: parent
    property date now: new Date()
    readonly property color accent: Commons.Color.accent
    readonly property color secondary: Commons.Util.alpha(Commons.Color.foreground, 0.8)
    property var weather: null
    property var player: Mpris.players.values.find(p => p.isPlaying) || Mpris.players.values[0] || null
    property real progress: 0
    property var sink: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: desk.sink ? [desk.sink] : []
    }
    property var stats: [0, 0, 0, 0]
    property var history: [[], [], []]
    property real total: 0
    property real idle: 0
    function panel(name) {
        Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "omarchy." + name]);
    }
    function tick() {
        now = new Date();
        progress = player && player.lengthSupported && player.positionSupported && player.length > 0 ? Math.min(1, player.position / player.length) : 0;
        let widget = host?.findPanelWidget?.("omarchy.weather");
        weather = widget?.children?.find(c => c.item?.forecastDays !== undefined)?.item || null;
    }
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: desk.tick()
    }
    Timer {
        interval: 4000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: sample.running = true
    }
    Process {
        id: sample
        command: ["bash", "-c", "head -1 /proc/stat; head -3 /proc/meminfo; cat /sys/class/drm/card1/gt/gt0/rps_act_freq_mhz /sys/class/backlight/intel_backlight/{brightness,max_brightness}"]
        stdout: StdioCollector {
            onStreamFinished: {
                let a = text.trim().split(/\n/);
                if (a.length < 7)
                    return;
                let c = a[0].trim().split(/\s+/).slice(1, 9).map(Number);
                let t = c.reduce((x, y) => x + y, 0), i = c[3] + c[4];
                let cpu = desk.total ? 100 * (1 - (i - desk.idle) / Math.max(1, t - desk.total)) : 0;
                desk.total = t;
                desk.idle = i;
                desk.stats = [Math.round(cpu), Math.round(100 * (1 - Number(a[3].split(/\s+/)[1]) / Number(a[1].split(/\s+/)[1]))), Number(a[4]), Math.round(100 * a[5] / a[6])];
                desk.history = desk.history.map((h, k) => h.concat(desk.stats[k]).slice(-28));
            }
        }
    }
    component Label: Text {
        color: Commons.Color.foreground
        font.pixelSize: 14
        font.family: "sans-serif"
        elide: Text.ElideRight
    }
    component Heading: Label {
        font.pixelSize: 11
        font.bold: true
        font.letterSpacing: 2
        color: desk.secondary
    }
    component Card: Rectangle {
        width: 276
        radius: 20
        color: Commons.Util.alpha(Commons.Color.background, 0.86)
        border.color: Commons.Util.alpha(Commons.Color.accent, 0.26)
    }
    component Button: Rectangle {
        property string caption
        signal pressed
        width: 40
        height: 29
        radius: 12
        color: mouse.containsMouse ? Commons.Util.alpha(Commons.Color.accent, 0.24) : Commons.Util.alpha(Commons.Color.accent, 0.1)
        Label {
            anchors.centerIn: parent
            text: parent.caption
            color: desk.accent
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.pressed()
        }
    }
    component Side: PanelWindow {
        property bool west: false
        screen: Quickshell.screens[0]
        anchors.left: west
        anchors.right: !west
        anchors.top: true
        margins.left: west ? 26 : 0
        margins.right: west ? 0 : 26
        margins.top: 64
        implicitWidth: 276
        implicitHeight: 582
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "fabi-widgets"
    }
    Side {
        west: true
        Column {
            spacing: 14
            Card {
                height: 158
                Column {
                    x: 20
                    y: 14
                    Heading {
                        text: Qt.formatDate(desk.now, "dddd").toUpperCase()
                    }
                    Label {
                        text: Qt.formatTime(desk.now, "HH:mm")
                        font.pixelSize: 68
                        font.weight: Font.Light
                        color: desk.accent
                    }
                    Label {
                        text: Qt.formatDate(desk.now, "d MMMM yyyy")
                        color: desk.secondary
                    }
                }
            }
            Card {
                height: 142
                Heading {
                    x: 19
                    y: 16
                    text: desk.weather?.reportLocation?.toUpperCase() || "WEATHER"
                    width: 238
                }
                Label {
                    x: 18
                    y: 36
                    font.pixelSize: 30
                    color: desk.accent
                    text: desk.weather?.current ? desk.weather.reportTempNum + desk.weather.tempUnit : "Open forecast"
                }
                Label {
                    x: 20
                    y: 79
                    width: 236
                    text: desk.weather?.current ? "Humidity  " + desk.weather.reportHumidity + "    Wind  " + desk.weather.reportWind : "Tap to view weather settings"
                }
                Label {
                    x: 20
                    y: 108
                    width: 236
                    color: desk.secondary
                    font.pixelSize: 12
                    text: (desk.weather?.forecastDays || []).slice(1, 4).map(d => desk.weather.dayName(d.date).slice(0, 3) + " " + desk.weather.bareTempForDay(d, "max")).join("     ")
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: desk.panel("weather")
                }
            }
            Card {
                height: 244
                Heading {
                    x: 19
                    y: 16
                    text: "NOW PLAYING"
                }
                Rectangle {
                    x: 19
                    y: 44
                    width: 66
                    height: 66
                    radius: 14
                    color: Commons.Util.alpha(Commons.Color.foreground, 0.18)
                    Label {
                        anchors.centerIn: parent
                        text: "♫"
                        font.pixelSize: 30
                        color: desk.accent
                    }
                    Image {
                        anchors.fill: parent
                        source: desk.player?.trackArtUrl || ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 144
                    }
                }
                Label {
                    x: 97
                    y: 53
                    width: 161
                    text: desk.player?.trackTitle || "Nothing playing"
                    font.bold: true
                }
                Label {
                    x: 97
                    y: 79
                    width: 161
                    color: desk.secondary
                    text: desk.player?.trackArtist || desk.player?.identity || "Waiting for audio"
                }
                Row {
                    x: 20
                    y: 119
                    spacing: 2
                    Repeater {
                        model: 34
                        Item {
                            required property int index
                            width: 5
                            height: 40
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 5
                                radius: 2.5
                                height: 3 + (desk.player?.isPlaying ? (desk.bands[parent.index] || 0) * 37 : 0)
                                color: Qt.tint(desk.secondary, Commons.Util.alpha(desk.accent, parent.index / 33))
                                Behavior on height {
                                    NumberAnimation {
                                        duration: 85
                                    }
                                }
                            }
                        }
                    }
                }
                Rectangle {
                    x: 20
                    y: 172
                    width: 236
                    height: 3
                    color: Commons.Util.alpha(Commons.Color.foreground, 0.18)
                    radius: 2
                    Rectangle {
                        width: parent.width * desk.progress
                        height: 3
                        color: desk.accent
                        radius: 2
                    }
                }
                Row {
                    x: 65
                    y: 191
                    spacing: 13
                    enabled: !!desk.player
                    opacity: enabled ? 1 : 0.45
                    Button {
                        caption: "◀◀"
                        onPressed: desk.player.previous()
                    }
                    Button {
                        caption: desk.player?.isPlaying ? "Ⅱ" : "▶"
                        onPressed: desk.player.togglePlaying()
                    }
                    Button {
                        caption: "▶▶"
                        onPressed: desk.player.next()
                    }
                }
            }
        }
    }
    Side {
        Column {
            spacing: 14
            Card {
                height: 229
                Heading {
                    x: 19
                    y: 15
                    text: Qt.formatDate(desk.now, "MMMM yyyy").toUpperCase()
                }
                Grid {
                    x: 19
                    y: 42
                    columns: 7
                    Repeater {
                        model: 49
                        Rectangle {
                            required property int index
                            property int day: index - 6 - (new Date(desk.now.getFullYear(), desk.now.getMonth(), 1).getDay() + 6) % 7
                            property bool today: index >= 7 && day === desk.now.getDate()
                            width: 34
                            height: 25
                            radius: 12
                            color: today ? desk.accent : "transparent"
                            Label {
                                anchors.centerIn: parent
                                font.pixelSize: 12
                                color: parent.today ? Commons.Color.background : parent.index < 7 ? desk.secondary : Commons.Color.foreground
                                text: parent.index < 7 ? ["M", "T", "W", "T", "F", "S", "S"][parent.index] : parent.day > 0 && parent.day <= new Date(desk.now.getFullYear(), desk.now.getMonth() + 1, 0).getDate() ? parent.day : ""
                            }
                        }
                    }
                }
            }
            Card {
                height: 155
                Heading {
                    x: 19
                    y: 15
                    text: "SYSTEM"
                }
                Column {
                    x: 19
                    y: 42
                    spacing: 6
                    Repeater {
                        model: 3
                        Item {
                            id: meter
                            required property int index
                            width: 238
                            height: 29
                            Label {
                                text: ["CPU", "RAM", "GPU"][meter.index]
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Row {
                                x: 46
                                spacing: 1
                                Repeater {
                                    model: 28
                                    Item {
                                        required property int index
                                        width: 3
                                        height: 26
                                        Rectangle {
                                            width: 3
                                            radius: 1.5
                                            anchors.bottom: parent.bottom
                                            color: meter.index === 1 ? desk.accent : desk.secondary
                                            height: Math.max(2, Math.min(26, (desk.history[meter.index][index + desk.history[meter.index].length - 28] || 0) * 26 / (meter.index === 2 ? 950 : 100)))
                                        }
                                    }
                                }
                            }
                            Label {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: 13
                                text: desk.stats[meter.index] + (meter.index === 2 ? " MHz" : "%")
                            }
                        }
                    }
                }
            }
            Card {
                height: 154
                Heading {
                    x: 19
                    y: 14
                    text: "QUICK CONTROLS"
                }
                Column {
                    x: 19
                    y: 37
                    spacing: 7
                    Repeater {
                        model: 2
                        Row {
                            id: line
                            required property int index
                            spacing: 5
                            Label {
                                width: 145
                                height: 29
                                verticalAlignment: Text.AlignVCenter
                                text: line.index === 0 ? "Volume   " + (desk.sink?.audio?.muted ? "Muted" : Math.round((desk.sink?.audio?.volume || 0) * 100) + "%") : "Brightness   " + desk.stats[3] + "%"
                            }
                            Repeater {
                                model: ["−", "+"]
                                Button {
                                    required property int index
                                    caption: index ? "+" : "−"
                                    onPressed: {
                                        if (line.index === 0)
                                            Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", index ? "5%+" : "5%-"]);
                                        else
                                            Quickshell.execDetached(["brightnessctl", "-d", "intel_backlight", "-n", "2", "set", index ? "+5%" : "5%-"]);
                                        sample.running = true;
                                    }
                                }
                            }
                        }
                    }
                    Row {
                        spacing: 8
                        Button {
                            width: 115
                            caption: "Network"
                            onPressed: desk.panel("network")
                        }
                        Button {
                            width: 115
                            caption: "Bluetooth"
                            onPressed: desk.panel("bluetooth")
                        }
                    }
                }
            }
        }
    }
}
