import QtQuick
import Quickshell
import "../common"

// Tooltip under a bar module: shown once the pointer rests on `target` for half a second, hidden when it leaves or
// clicks. Plain text: tracks, network and device names come from other programs. The window exists only while shown,
// with the text it opened with.

// WARN: never resize a shown popup: with the software backend it keeps the old size and draws over the old text.
// A text that changes while shown (volume scrolled, the minute) shows on the next hover.
Scope {
  id: tip

  required property Item target
  property string text: ""
  property bool hovered: false
  property bool open: false
  property string shown: ""
  property bool dismissed: false // clicked: no tooltip again until the pointer leaves

  function dismiss() {
    open = false
    dismissed = true
  }

  onHoveredChanged: if (!hovered) {
    open = false
    dismissed = false
  }

  Timer {
    interval: 500
    running: tip.hovered && !tip.open && !tip.dismissed && tip.text !== ""
    onTriggered: {
      tip.shown = tip.text
      tip.open = true
    }
  }

  LazyLoader {
    active: tip.open

    PopupWindow {
      // Centred under the module (default edges and gravity: the popup's top left sits on rect's top left).
      anchor.item: tip.target
      anchor.rect.x: Math.round((tip.target.width - implicitWidth) / 2)
      anchor.rect.y: tip.target.height
      implicitWidth: label.implicitWidth + 16
      implicitHeight: label.implicitHeight + 10
      color: "transparent"
      visible: true

      Rectangle {
        anchors.fill: parent
        radius: 6
        color: Theme.base
        border.color: Theme.track

        Text {
          id: label

          anchors.centerIn: parent
          text: tip.shown
          color: Theme.fg
          font.family: Theme.font
          font.pixelSize: 12
          textFormat: Text.PlainText
        }
      }
    }
  }
}
