//@ pragma Env QT_QUICK_BACKEND=software
// Always running, so software rendering: GL loads Mesa, LLVM and NVIDIA EGL at start, ~15 MB private more per process.
// Draws no shader effect (MultiEffect, ShaderEffect): static step `qs-backend`. Why: docs/sway.md.
import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import "common"
import "polkit/agent.mjs" as Agent

// polkit authentication agent: the password card when an app asks for an admin action (pkexec, Thunar admin:///,
// GNOME Disks). Always running, started by ./polkit/run (sway autostart), so it is never inside another panel's
// process. The card is a PanelShell with keepAlive: Esc, a click outside or a workspace switch cancel the request, and
// the app gets "not authorized". Text rules in polkit/agent.mjs. Spec: docs/specs/polkit-agent.md.
ShellRoot {
  id: root

  // HACK: qmllint cannot resolve Quickshell's AuthFlow type; Quickshell itself loads it. Read once, as var.
  readonly property var flow: agent.flow // qmllint disable unresolved-type

  PolkitAgent {
    id: agent
  }

  LazyLoader {
    active: agent.isActive && root.flow !== null

    PanelShell {
      id: win

      readonly property var flow: root.flow
      readonly property var note: Agent.note({
        supplementaryMessage: flow ? flow.supplementaryMessage : "",
        supplementaryIsError: flow ? flow.supplementaryIsError : false,
        failed: flow ? flow.failed : false
      })
      property bool checking: false

      function submit() {
        if (!flow || !flow.isResponseRequired || field.text === "") return
        checking = true
        flow.submit(field.text)
        field.text = ""
      }

      keepAlive: true
      WlrLayershell.namespace: "sway-polkit"
      onDismissed: if (flow) flow.cancelAuthenticationRequest()
      // A request queued right behind the last one reuses this window.
      onFlowChanged: {
        checking = false
        field.text = ""
      }

      // A wrong password asks again: the field takes input once more.
      Connections {
        target: win.flow
        function onIsResponseRequiredChanged() { if (win.flow.isResponseRequired) win.checking = false }
      }

      PanelCard {
        id: card

        anchors.right: undefined
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.3)
        width: 420
        height: content.implicitHeight + 40

        Column {
          id: content

          anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
          spacing: 14

          Row {
            spacing: 12

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "󰌾"
              color: win.accent
              font.family: win.font
              font.pixelSize: 26
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              textFormat: Text.PlainText
              text: "Authentication required"
              color: win.fg
              font.family: win.font
              font.pixelSize: 16
              font.bold: true
            }
          }

          // From the app's polkit policy: attacker-chosen text for a malicious app, so plain text only.
          Text {
            width: parent.width
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: win.flow ? win.flow.message : ""
            color: win.fg
            font.family: win.font
            font.pixelSize: 14
          }

          Text {
            width: parent.width
            elide: Text.ElideMiddle
            textFormat: Text.PlainText
            text: win.flow ? win.flow.actionId : ""
            color: win.dim
            font.family: win.font
            font.pixelSize: 11
          }

          Rectangle {
            width: parent.width
            height: 40
            radius: 8
            color: win.track
            border.color: win.note.error ? win.error : win.accent
            border.width: 1

            TextInput {
              id: field

              anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
              verticalAlignment: TextInput.AlignVCenter
              focus: true
              enabled: !win.checking
              echoMode: win.flow && win.flow.responseVisible ? TextInput.Normal : TextInput.Password
              passwordCharacter: "●"
              color: win.fg
              font.family: win.font
              font.pixelSize: 15
              Keys.onReturnPressed: win.submit()
              Keys.onEnterPressed: win.submit()
              Keys.onEscapePressed: win.dismiss()

              Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: field.text === ""
                textFormat: Text.PlainText
                text: win.checking ? "Checking…" : Agent.prompt(win.flow ? win.flow.inputPrompt : "")
                color: win.dim
                font: field.font
              }
            }
          }

          Text {
            width: parent.width
            visible: text !== ""
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: win.note.text
            color: win.note.error ? win.error : win.dim
            font.family: win.font
            font.pixelSize: 12
          }

          Row {
            anchors.right: parent.right
            spacing: 10

            Chip {
              label: "Cancel"
              onPressed: win.dismiss()
            }

            Chip {
              label: "Authenticate"
              active: true
              onPressed: win.submit()
            }
          }
        }
      }
    }
  }
}
