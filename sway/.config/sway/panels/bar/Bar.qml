import QtQuick
import Quickshell
import Quickshell.I3
import Quickshell.Wayland
import "../common"

// Top bar, one per screen: menu button, that screen's workspaces and the binding mode on the left, the clock in the
// middle of the screen whatever the left side holds. Runs in panels/shell.qml, or alone in panels/bar-dev.qml while it
// is written. Spec: docs/specs/bar.md.
Scope {
  id: bar

  property string mode: "default" // Sway binding mode; "default" = none shown

  // Path under $HOME, written out so static step sway-paths checks it exists.
  function run(path) {
    Quickshell.execDetached([Quickshell.env("HOME") + "/" + path])
  }

  SystemClock {
    id: clock

    precision: SystemClock.Minutes
  }

  // Quickshell.I3 has no binding mode property: Sway sends it as a `mode` event.
  I3IpcListener {
    subscriptions: ["mode"]
    onIpcEvent: event => {
      if (event.type === "mode") bar.mode = JSON.parse(event.data).change
    }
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

      // Centred on the screen, not in the space the sides leave: it stays put when workspaces come and go.
      BarText {
        anchors.centerIn: parent
        height: parent.height
        leftPadding: 10
        rightPadding: 10
        text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm")
        clickable: true
        onClicked: bar.run(".config/sway/panels/calendar/toggle")
      }
    }
  }
}
