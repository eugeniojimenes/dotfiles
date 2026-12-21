import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import "common"

// Lock screen: ext-session-lock, PAM, blurred backdrop, clock, password field.
// Backdrop = per-output screenshots the `lock` script takes with grim right before locking.
// Safety comes from the protocol, not from this file: if this process dies while locked, Sway keeps every output
// covered until another locker unlocks it. Unlock only happens on PAM success.
ShellRoot {
  id: root
  // WARN: no reload on file change (Quickshell's default): reloading while locked recreates the lock surfaces on
  // outputs that have them, Sway drops the client for it and the screen turns red. Static step lock-reload.
  settings.watchFiles: false

  readonly property string shots: Quickshell.env("SWAY_LOCK_SHOTS")
  readonly property string marker: Quickshell.env("SWAY_LOCK_MARKER")
  readonly property bool dry: Quickshell.env("SWAY_LOCK_DRY") === "1"   // parse/run without locking, for testing

  readonly property color fg: Theme.fg
  readonly property color dim: Theme.subtext0 // brighter than Theme.dim: read over a blurred photo
  readonly property color accent: Theme.accent
  readonly property color error: Theme.error
  readonly property string font: Theme.font

  property string password: ""
  property bool checking: false
  property int failures: 0
  property string message: ""
  property date now: new Date()

  function submit() {
    if (checking || password === "") return
    checking = true
    message = ""
    if (!pam.start()) {
      checking = false
      message = "Authentication unavailable"
    }
  }

  Timer {
    interval: 1000
    running: true
    repeat: true
    onTriggered: root.now = new Date()
  }

  // Tells the `lock` script the session is really locked, so swayidle's before-sleep can let the machine sleep.
  Process { id: signalLocked; command: ["touch", root.marker] }

  PamContext {
    id: pam
    config: "swaylock"   // /etc/pam.d/swaylock = `auth include login`, same rules as the console login

    onResponseRequiredChanged: if (responseRequired) respond(root.password)

    onCompleted: result => {
      root.checking = false
      if (result === PamResult.Success) {
        lock.locked = false
      } else {
        root.failures++
        root.password = ""
        root.message = "Wrong password" + (root.failures > 1 ? " (" + root.failures + ")" : "")
      }
    }

    onError: error => {
      root.checking = false
      root.password = ""
      root.message = "Authentication error"
    }
  }

  WlSessionLock {
    id: lock
    locked: !root.dry

    // HACK: Quickshell 0.3.2 emits lockStateChanged on lock only, and `locked` still reads true when secure drops on
    // unlock: quit on secure going back to false. A process left running makes `lock` see "already locked" and skip.
    onSecureStateChanged: {
      if (secure && root.marker !== "") signalLocked.running = true
      else if (!secure) Qt.quit()
    }

    // One surface per output; each shows its own screenshot.
    WlSessionLockSurface {
      id: surface
      color: Theme.base

      Image {
        id: shot
        anchors.fill: parent
        source: root.shots !== "" && surface.screen ? "file://" + root.shots + "/" + surface.screen.name + ".png" : ""
        fillMode: Image.PreserveAspectCrop
        cache: false
        visible: false
      }

      MultiEffect {
        anchors.fill: parent
        source: shot
        visible: shot.status === Image.Ready
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        blurMultiplier: 1.5
        brightness: -0.25
      }

      Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.base, 0.4)
      }

      Column {
        anchors.centerIn: parent
        spacing: 18

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: Qt.formatTime(root.now, "HH:mm")
          color: root.fg
          font.family: root.font
          font.pixelSize: 96
          font.bold: true
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: Qt.formatDate(root.now, "dddd, MMMM d")
          color: root.dim
          font.family: root.font
          font.pixelSize: 20
        }

        Item { width: 1; height: 24 }

        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          width: 340
          height: 52
          radius: 26
          color: Qt.alpha(Theme.base, 0.8)
          border.width: 2
          border.color: root.message !== "" ? root.error : (field.activeFocus ? root.accent : Theme.surface1)

          Text {
            anchors.left: parent.left
            anchors.leftMargin: 22
            anchors.verticalCenter: parent.verticalCenter
            text: "󰌾"
            color: root.dim
            font.family: root.font
            font.pixelSize: 18
          }

          TextInput {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 54
            anchors.rightMargin: 22
            verticalAlignment: TextInput.AlignVCenter
            focus: true
            enabled: !root.checking
            echoMode: TextInput.Password
            passwordCharacter: "●"
            color: root.fg
            font.family: root.font
            font.pixelSize: 16
            text: root.password
            onTextEdited: { root.password = text; root.message = "" }
            Keys.onReturnPressed: root.submit()
            Keys.onEnterPressed: root.submit()
            Keys.onEscapePressed: root.password = ""

            Text {
              anchors.verticalCenter: parent.verticalCenter
              visible: field.text === ""
              textFormat: Text.PlainText
              text: root.checking ? "Checking…" : "Password"
              color: Theme.dim
              font: field.font
            }
          }
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          height: 20
          textFormat: Text.PlainText
          text: root.message
          color: root.error
          font.family: root.font
          font.pixelSize: 14
        }
      }
    }
  }
}
