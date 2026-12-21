import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Widgets
import "../common"
import "modules.mjs" as Modules
import "../common/battery.mjs" as Battery
import "../common/profiles.mjs" as Profiles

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
  readonly property var profiles: Profiles.PROFILES.filter(p => p.name !== "performance" || PowerProfiles.hasPerformanceProfile)
  // Interface the network tooltip reads its address from: the cable while it is in, else Wi-Fi.
  readonly property var netDevice: wired !== null && wired.connected ? wired : wifiNet !== null ? wifi : null
  property string ip: ""

  height: parent.height

  // Volume of a node is only live while something tracks it.
  PwObjectTracker { objects: [side.sink] }

  // IPv4 address for the network tooltip, read when the pointer reaches the icon, before the tooltip opens with it:
  // Quickshell.Networking has none.
  Process {
    id: ipRead

    command: ["ip", "-4", "-o", "addr", "show", "dev", side.netDevice ? side.netDevice.name : "lo"]
    stdout: StdioCollector {
      onStreamFinished: side.ip = Modules.ipv4(text)
    }
  }

  BarText {
    readonly property var line: Modules.media(side.scope.player)

    visible: line !== null
    leftPadding: 10
    rightPadding: 10
    text: line ? line.text : ""
    textColor: line && line.playing ? Theme.playing : Theme.dim
    clickable: true
    tip: Modules.mediaTip(side.scope.player)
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

      model: ScriptModel { values: SystemTray.items.values.filter(item => item.status !== Status.Passive) }

      IconImage {
        id: trayIcon

        required property var modelData

        anchors.verticalCenter: parent.verticalCenter
        implicitSize: 16
        source: modelData.icon

        MouseArea {
          id: trayArea

          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
          cursorShape: Qt.PointingHandCursor
          onPressed: trayTip.dismiss()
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

        BarTip {
          id: trayTip

          target: trayIcon
          text: trayIcon.modelData.tooltipTitle || trayIcon.modelData.title
          hovered: trayArea.containsMouse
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
    tip: bell.tooltip ?? ""
    buttons: Qt.LeftButton | Qt.MiddleButton
    onClicked: button => {
      if (button === Qt.MiddleButton) side.scope.run(".config/sway/bin/dnd", ["toggle"])
      else side.scope.run(".config/sway/panels/notifications/toggle")
    }
  }

  BarText {
    readonly property var input: ({
      wifiEnabled: Networking.wifiEnabled,
      wired: side.wired !== null && side.wired.connected,
      wifi: side.wifiNet !== null,
      ssid: side.wifiNet ? side.wifiNet.name : "",
      strength: side.wifiNet ? side.wifiNet.signalStrength : 0,
      ip: side.netDevice ? side.ip : "",
    })
    readonly property var net: Modules.network(input)

    leftPadding: 10
    rightPadding: 10
    text: net.icon
    textColor: net.off ? Theme.dim : Theme.fg
    clickable: true
    tip: Modules.networkTip(input)
    onHoveredChanged: if (hovered) {
      side.ip = ""
      ipRead.running = true
    }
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
    tip: Modules.bluetoothTip({ enabled: side.adapter !== null && side.adapter.enabled, names: side.linked.map(d => d.name) })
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
    tip: Modules.volumeTip(side.sink && side.sink.audio ? side.sink.audio.volume : 0,
                           side.sink && side.sink.audio ? side.sink.audio.muted : true,
                           side.sink ? side.sink.description || side.sink.nickname || side.sink.name : "No output")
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
    tip: "Display (scroll: brightness)"
    onClicked: side.scope.run(".config/sway/panels/display/toggle")
    onScrolled: up => side.scope.run(".config/sway/bin/osd", ["brightness", up ? "up" : "down"])
  }

  // A click steps to the next profile, with the popup the menu's Power profile entry shows.
  BarText {
    readonly property string name: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver"
                                 : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property var profile: Profiles.PROFILES.find(p => p.name === name) ?? Profiles.PROFILES[1]

    leftPadding: 10
    rightPadding: 10
    text: profile.icon
    textColor: profile.name === "power-saver" ? Theme.green : profile.name === "performance" ? Theme.peach : Theme.subtext0
    clickable: true
    tip: `Power profile: ${profile.name} (click: next)`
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
    tip: Battery.status(dev.state, dev.timeToEmpty, dev.timeToFull)
    onClicked: side.scope.run(".config/sway/panels/power/toggle")
  }
}
