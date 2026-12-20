import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets
import "../common"
import "modules.mjs" as Modules

// Right side of one screen's bar: track, tray, bell, network, Bluetooth, volume, display, power profile, battery. Each
// reads its service live (the panels use the same ones) and a click opens its panel. Shared state (track, bell) comes
// from Bar.qml. Spec: docs/specs/bar.md.
Row {
  // WARN: never `status`: inside the tray's IconImage that name is Image.status, the root's id is out of reach.
  id: side

  required property var scope

  readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
  readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired) ?? null
  readonly property var wifiNet: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
  readonly property var adapter: Bluetooth.defaultAdapter // qmllint disable unresolved-type
  readonly property var linked: adapter ? adapter.devices.values.filter(d => d.connected) : []
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var profiles: Modules.PROFILES.filter(p => p.name !== "performance" || PowerProfiles.hasPerformanceProfile)

  height: parent.height

  // Volume of a node is only live while something tracks it.
  PwObjectTracker { objects: [side.sink] }

  BarText {
    readonly property var line: Modules.media(side.scope.player)

    visible: line !== null
    leftPadding: 10
    rightPadding: 10
    text: line ? line.text : ""
    textColor: line && line.playing ? Theme.playing : Theme.dim
    clickable: true
    buttons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: button => side.scope.run(".config/sway/bin/media",
                                        [button === Qt.RightButton ? "next" : button === Qt.MiddleButton ? "previous" : "toggle"])
  }

  // Tray: waybar hides passive items (an app idle in the tray that asks for no attention) by default; so does this.
  Row {
    id: trayRow

    visible: trayItems.count > 0
    leftPadding: 10
    rightPadding: 10
    spacing: 8
    height: parent.height

    Repeater {
      id: trayItems

      model: SystemTray.items.values.filter(item => item.status !== Status.Passive)

      IconImage {
        id: trayIcon

        required property var modelData

        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 16
        source: modelData.icon

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
          cursorShape: Qt.PointingHandCursor
          onClicked: mouse => {
            const item = trayIcon.modelData
            if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
            else if (mouse.button === Qt.LeftButton && !item.onlyMenu) item.activate()
            else if (item.hasMenu) {
              // Native Qt menu under the icon: needs `//@ pragma UseQApplication` in the root file.
              item.display(trayIcon.QsWindow.window, trayIcon.mapToItem(null, 0, 0).x, trayRow.height)
            }
          }
          onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y, false)
        }
      }
    }
  }

  BarText {
    readonly property var bell: side.scope.bell

    leftPadding: 10
    rightPadding: 10
    text: bell.text
    textColor: bell.class === "share" ? Theme.error : bell.class === "dnd" ? Theme.yellow
             : bell.class === "unread" ? Theme.accent : Theme.subtext0
    clickable: true
    buttons: Qt.LeftButton | Qt.MiddleButton
    onClicked: button => {
      if (button === Qt.MiddleButton) side.scope.run(".config/sway/bin/dnd", ["toggle"])
      else side.scope.run(".config/sway/panels/notifications/toggle")
    }
  }

  BarText {
    readonly property var net: Modules.network({
      wifiEnabled: Networking.wifiEnabled,
      wired: side.wired !== null && side.wired.connected,
      wifi: side.wifiNet !== null,
      strength: side.wifiNet ? side.wifiNet.signalStrength : 0,
    })

    leftPadding: 10
    rightPadding: 10
    text: net.icon
    textColor: net.off ? Theme.dim : Theme.fg
    clickable: true
    onClicked: side.scope.run(".config/sway/panels/network/toggle")
  }

  BarText {
    readonly property var bt: Modules.bluetooth({
      enabled: side.adapter !== null && side.adapter.enabled,
      connected: side.linked.length > 0,
      battery: side.linked.filter(d => d.batteryAvailable).map(d => d.battery)[0] ?? null,
    })

    leftPadding: 10
    rightPadding: 10
    text: bt.text
    textColor: bt.off ? Theme.dim : Theme.fg
    clickable: true
    onClicked: side.scope.run(".config/sway/panels/bluetooth/toggle")
  }

  BarText {
    readonly property var vol: Modules.volume(side.sink && side.sink.audio ? side.sink.audio.volume : 0,
                                              side.sink && side.sink.audio ? side.sink.audio.muted : true)

    leftPadding: 10
    rightPadding: 10
    text: vol.text
    textColor: vol.off ? Theme.dim : Theme.fg
    clickable: true
    buttons: Qt.LeftButton | Qt.RightButton
    onClicked: button => {
      if (button === Qt.RightButton) side.scope.run(".config/sway/bin/osd", ["volume", "mute"])
      else side.scope.run(".config/sway/panels/sound/toggle")
    }
    onScrolled: up => side.scope.run(".config/sway/bin/osd", ["volume", up ? "up" : "down"])
  }

  BarText {
    leftPadding: 10
    rightPadding: 10
    text: "󰍹"
    clickable: true
    onClicked: side.scope.run(".config/sway/panels/display/toggle")
    onScrolled: up => side.scope.run(".config/sway/bin/osd", ["brightness", up ? "up" : "down"])
  }

  // A click steps to the next profile, with the popup the menu's Power profile entry shows.
  BarText {
    readonly property string name: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver"
                                 : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property var profile: Modules.PROFILES.find(p => p.name === name) ?? Modules.PROFILES[1]

    leftPadding: 10
    rightPadding: 10
    text: profile.icon
    textColor: profile.name === "power-saver" ? Theme.green : profile.name === "performance" ? Theme.peach : Theme.subtext0
    clickable: true
    onClicked: {
      const next = Modules.nextProfile(side.profiles.map(p => p.name), profile.name)
      side.scope.run(".config/sway/bin/osd", ["switch", "profile", next])
      PowerProfiles.profile = next === "power-saver" ? PowerProfile.PowerSaver
                            : next === "performance" ? PowerProfile.Performance : PowerProfile.Balanced
    }
  }

  // Laptop battery only: a desktop shows nothing here, as waybar did.
  BarText {
    readonly property var dev: UPower.displayDevice
    readonly property var charge: Modules.battery(dev.percentage, dev.state)

    visible: UPower.devices.values.some(d => d.isLaptopBattery)
    leftPadding: 10
    rightPadding: 10
    text: charge.text
    textColor: charge.level === "charging" ? Theme.green : charge.level === "critical" ? Theme.error
             : charge.level === "warning" ? Theme.yellow : Theme.fg
    clickable: true
    onClicked: side.scope.run(".config/sway/panels/power/toggle")
  }
}
