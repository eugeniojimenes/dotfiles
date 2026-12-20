import QtQuick
import "../common"

// One bar module: text (often a Nerd Font glyph) on an optional fill, full bar height. clickable = pointer cursor and
// clicked().
Rectangle {
  id: module

  property alias text: label.text
  property alias textColor: label.color
  property alias font: label.font
  property color fill: "transparent"
  property int leftPadding: 0
  property int rightPadding: 0
  property bool clickable: false

  signal clicked()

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
    anchors.fill: parent
    enabled: module.clickable
    cursorShape: Qt.PointingHandCursor
    onClicked: module.clicked()
  }
}
