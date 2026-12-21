import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import "../common"
import "indicators.mjs" as Indicators
import "modules.mjs" as Modules
import "../common/media.mjs" as Media

// Top bar, one per screen: menu button, that screen's workspaces and the binding mode on the left, the clock in the
// middle of the screen whatever the left side holds, the toggle icons (indicators.mjs) left of the clock, the status
// modules (Status.qml) on the right. Runs in panels/shell.qml, or alone in panels/bar-dev.qml while it
// is written. Spec: docs/specs/bar.md.
Scope {
  id: bar

  property string mode: "default" // Sway binding mode; "default" = none shown
  property var on: ({}) // indicator name -> on
  readonly property var plainBell: ({ text: "󰂚", class: "idle" }) // daemon never ran, or its file unreadable
  property var bell: plainBell // Notify.bell's JSON, from the daemon's file
  property string chosen: "" // player picked in the sound panel (bin/media pick), "" = follow the playing one
  property var wasPlaying: null // instances playing at the last change, null before the first (Modules.clearsPick)
  readonly property list<string> playingNow: Mpris.players.values.filter(p => p.isPlaying).map(Media.instance)
  readonly property var player: Media.mediaPlayer(Mpris.players.values, chosen)

  // Path under $HOME, written out so static step sway-paths checks it exists.
  function run(path, args) {
    Quickshell.execDetached([Quickshell.env("HOME") + "/" + path].concat(args ?? []))
  }

  function setOn(name, value) {
    const next = Object.assign({}, on)
    next[name] = value
    on = next
  }

  // Runs `bin/<name> status` again; one already running reads again once it ends, so no change is missed.
  function refresh(name) {
    const read = statusReads.instances.find(p => p.modelData === name)
    if (!read) return
    if (read.running) read.again = true
    else read.running = true
  }

  onPlayingNowChanged: {
    if (Modules.clearsPick(wasPlaying, playingNow, chosen)) pickFile.setText("")
    wasPlaying = Array.from(playingNow) // a copy: a list property read is a live reference
  }

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  // Quickshell.I3 has no binding mode property: Sway sends it as a `mode` event. `output` comes on every output change
  // Sway applies (`{"change": "unspecified"}`), HDR typed by hand or a monitor plugged back in included.
  I3IpcListener {
    subscriptions: ["mode", "output"]
    onIpcEvent: event => {
      if (event.type === "mode") bar.mode = JSON.parse(event.data).change
      else if (event.type === "output") bar.refresh("hdr")
    }
  }

  // Mode Sway is in when the bar starts or reloads: the event above only reports changes.
  Process {
    running: true
    command: ["swaymsg", "-r", "-t", "get_binding_state"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          bar.mode = JSON.parse(text).name
        } catch (e) {
          bar.mode = "default"
        }
      }
    }
  }

  // State stays in the scripts: read once at start, again on `bar refresh NAME` (bin/bar-refresh) or Sway's event.
  Variants {
    id: statusReads

    model: Indicators.SCRIPTED

    Process {
      required property string modelData
      property bool again: false

      running: true
      command: [Quickshell.env("HOME") + "/.config/sway/bin/" + modelData, "status"]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: bar.setOn(modelData, Indicators.isOn(text))
      }
      onRunningChanged: if (!running && again) {
        again = false
        running = true
      }
    }
  }

  IpcHandler {
    target: "bar"

    function refresh(name: string): void { bar.refresh(name) }
  }

  // The daemon writes its modes here on each change (panels/notifications/Notifications.qml): read in this process
  // or in bar-dev.qml alike. Missing file (daemon never ran) = no mode.
  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/sway-notification-modes"
    blockLoading: true
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: bar.setOn("dnd", Indicators.dndOn(text()))
    onLoadFailed: bar.setOn("dnd", false)
  }

  // Bell state, written by the notification daemon on each change (notifications/Notifications.qml). Missing file =
  // the daemon never ran: plain bell.
  FileView {
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/sway-notification-bell"
    blockLoading: true
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        bar.bell = JSON.parse(text())
      } catch (e) {
        bar.bell = bar.plainBell
      }
    }
    onLoadFailed: bar.bell = bar.plainBell
  }

  // The pick, shared with bin/media and the sound panel's media card.
  FileView {
    id: pickFile

    path: Quickshell.env("XDG_RUNTIME_DIR") + "/sway-media-player"
    blockLoading: true
    atomicWrites: false
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: bar.chosen = text().trim()
    onLoadFailed: bar.chosen = ""
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: win

      required property var modelData

      screen: modelData
      anchors {
        top: true
        left: true
        right: true
      }
      implicitHeight: 26
      color: Theme.base
      WlrLayershell.namespace: "sway-bar"

      Row {
        anchors {
          left: parent.left
          top: parent.top
          bottom: parent.bottom
        }

        BarText {
          leftPadding: 10
          rightPadding: 12
          text: "󱓞"
          textColor: Theme.accent
          font.pixelSize: 15
          clickable: true
          tip: "Menu (Super+Space)"
          onClicked: bar.run(".config/sway/panels/menu/toggle")
        }

        Repeater {
          model: ScriptModel {
            values: I3.workspaces.values
              .filter(ws => ws.monitor && ws.monitor.name === win.screen.name)
              .sort((a, b) => a.number - b.number)
          }

          BarText {
            required property var modelData

            leftPadding: 8
            rightPadding: 8
            text: modelData.name
            textColor: modelData.focused ? Theme.base : Theme.dim
            font.bold: modelData.focused
            fill: modelData.urgent ? Theme.error : modelData.focused ? Theme.accent : "transparent"
            clickable: true
            onClicked: modelData.activate()
          }
        }

        BarText {
          visible: bar.mode !== "default"
          leftPadding: 8
          rightPadding: 8
          text: bar.mode
          textColor: Theme.base
          fill: Theme.yellow
        }
      }

      Status {
        anchors {
          right: parent.right
          top: parent.top
          bottom: parent.bottom
        }
        scope: bar
      }

      // Clock centred on the screen, not in the space the sides leave: it stays put when workspaces come and go, icons
      // turn on or off, or the off ones slide out. Icons that are on sit left of it; with the pointer over the row, the
      // off ones slide out further left, dimmed, one click from turning on.
      Row {
        x: Math.round((parent.width - clockText.width) / 2) - offIcons.width - onIcons.width
        height: parent.height

        HoverHandler { id: hover }

        Item {
          id: offIcons

          width: hover.hovered ? offRow.implicitWidth : 0
          height: parent.height
          clip: true

          Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

          Row {
            id: offRow

            anchors.right: parent.right
            height: parent.height

            Repeater {
              // ScriptModel: a plain array would remake every icon on each toggle, tooltip timers and hover lost.
              model: ScriptModel { values: Indicators.INDICATORS.filter(ind => ind.offTip !== null && !bar.on[ind.name]) }

              BarText {
                required property var modelData

                leftPadding: 8
                rightPadding: 8
                text: modelData.icon
                textColor: Theme.dim
                clickable: true
                tip: modelData.offTip
                onClicked: {
                  const [script, ...args] = Indicators.run(modelData, false)
                  bar.run(".config/sway/bin/" + script, args)
                }
              }
            }
          }
        }

        Row {
          id: onIcons

          height: parent.height

          Repeater {
            model: ScriptModel { values: Indicators.INDICATORS.filter(ind => bar.on[ind.name]) }

            BarText {
              required property var modelData

              leftPadding: 8
              rightPadding: 8
              text: modelData.icon
              textColor: modelData.name === "record" ? Theme.error : Theme.yellow
              clickable: true
              tip: modelData.onTip
              onClicked: {
                const [script, ...args] = Indicators.run(modelData, true)
                bar.run(".config/sway/bin/" + script, args)
              }
            }
          }
        }

        BarText {
          id: clockText

          leftPadding: 10
          rightPadding: 10
          text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm")
          clickable: true
          tip: Qt.formatDateTime(clock.date, "dddd, d MMMM yyyy")
          onClicked: bar.run(".config/sway/panels/calendar/toggle")
        }
      }
    }
  }
}
