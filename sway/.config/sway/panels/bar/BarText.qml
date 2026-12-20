import QtQuick
import "../common"

// One bar module: text (often a Nerd Font glyph) on an optional fill, full bar height. clickable = pointer cursor,
// clicked(button) for the buttons in `buttons` (left only by default) and scrolled(up) for the wheel. `tip` = tooltip
// text (BarTip.qml), clickable modules only; hovered while the pointer is on it.
Rectangle {
  id: module

  property alias text: label.text
  property alias textColor: label.color
  property alias font: label.font
  property color fill: "transparent"
  property int leftPadding: 0
  property int rightPadding: 0
  property bool clickable: false
  property int buttons: Qt.LeftButton
  property string tip: ""
  readonly property bool hovered: area.containsMouse

  signal clicked(int button)
  signal scrolled(bool up)

  implicitWidth: label.implicitWidth + leftPadding + rightPadding
  height: parent ? parent.height : 26
  color: fill

  Text {
    id: label

    x: module.leftPadding
    anchors.verticalCenter: parent.verticalCenter
    color: Theme.fg
    font.family: Theme.font
    font.pixelSize: 13
    textFormat: Text.PlainText
  }

  MouseArea {
    id: area

    anchors.fill: parent
    enabled: module.clickable
    hoverEnabled: true
    acceptedButtons: module.buttons
    cursorShape: Qt.PointingHandCursor
    onPressed: tooltip.dismiss()
    onClicked: mouse => module.clicked(mouse.button)
    onWheel: wheel => {
      if (wheel.angleDelta.y !== 0) module.scrolled(wheel.angleDelta.y > 0)
    }
  }

  BarTip {
    id: tooltip

    target: module
    text: module.tip
    hovered: area.containsMouse
  }
}
