import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Wayland
import "common"
import "menu/menu.mjs" as Menu

// Super+Space menu (and the bar's menu icon). Opens small: one column with the categories. Entering one grows the card
// to two columns, categories left, the entered one right (Apps = icon grid, the rest = list). Typing searches the whole
// tree (menu/menu.mjs, all in memory) in one list; typed inside the apps grid it filters the grid instead.
// One process per open: nothing runs once it is closed. Spec: docs/specs/menu.md.
ShellRoot {
  PanelShell {
    id: win

    property string menu: "" // submenu shown, "" = the start
    property bool inside: false // two columns: cursor in the right one
    property int cursor: 0
    property string outputsJson: "" // swaymsg -t get_outputs, once per open (Toggle › HDR)
    readonly property string profile: PowerProfiles.profile === PowerProfile.PowerSaver ? "power-saver"
      : PowerProfiles.profile === PowerProfile.Performance ? "performance" : "balanced"
    readonly property var apps: DesktopEntries.applications.values.filter(entry => !entry.noDisplay).map(entry => ({
      id: entry.id, name: entry.name, icon: entry.icon, generic: entry.genericName
    }))
    readonly property var list: Menu.items({
      opacity: opacityFile.text().trim() || "0.98",
      profile: profile,
      hibernates: Menu.hibernates(resumeFile.text()),
      hdr: Menu.hdrCapable(outputsJson)
    }, apps)
    readonly property var categories: Menu.rows(list, "", "")
    readonly property string category: Menu.category(list, menu)

    // Views: start (one column), grid (Apps), results (search, full width), else the category's list.
    readonly property bool results: search.text.trim() !== "" && !(menu === "apps" && inside)
    readonly property bool grid: menu === "apps" && !results
    readonly property bool start: menu === "" && !results
    readonly property var rows: Menu.rows(list, results ? "" : menu, search.text)

    // Pick-one list (opacity, power profile): Space applies the highlighted option and the menu stays open.
    readonly property bool choices: !results && inside && rows.length > 0 && rows[0].choice
    // What the rows are, without what they show: a check mark that moved is still the same list.
    readonly property string rowIds: rows.map(row => row.id).join("\n")

    readonly property int columns: 6
    readonly property int rowHeight: 44

    function open(id, enter) {
      menu = id
      inside = enter
      search.text = ""
    }

    // One level up: a deeper submenu to its parent, a category to the start with the cursor on it.
    function up() {
      const from = menu
      const parent = Menu.parentOf(list, from)
      open(parent, parent !== "")
      cursor = Math.max(0, rows.findIndex(row => row.id === from))
    }

    function moveCategory(delta) {
      const index = categories.findIndex(row => row.id === category)
      open(categories[Menu.step(index, delta, categories.length)].id, false)
    }

    function activate(row) {
      if (!row) return
      if (row.submenu) {
        open(row.id, true)
        return
      }
      Quickshell.execDetached(row.run)
      Qt.quit()
    }

    // True = key used. On the category column the arrows change category, everywhere else they move the cursor.
    function press(event) {
      const onCategories = !start && !results && !inside
      const empty = search.text === ""
      const page = grid ? Math.max(1, Math.floor(content.height / appGrid.cellHeight)) * columns
        : Math.max(1, Math.floor(content.height / rowHeight) - 1)
      switch (event.key) {
      case Qt.Key_Escape:
        if (!empty) search.text = ""
        else if (menu !== "") up()
        else Qt.quit()
        return true
      case Qt.Key_Down:
      case Qt.Key_Up: {
        const delta = event.key === Qt.Key_Down ? 1 : -1
        if (onCategories) moveCategory(delta)
        else if (grid) cursor = Menu.lineStep(cursor, delta, columns, rows.length)
        else cursor = Menu.step(cursor, delta, rows.length)
        return true
      }
      case Qt.Key_Tab:
      case Qt.Key_Backtab: {
        const delta = event.key === Qt.Key_Tab ? 1 : -1
        if (onCategories) moveCategory(delta)
        else cursor = Menu.step(cursor, delta, rows.length)
        return true
      }
      case Qt.Key_PageDown:
      case Qt.Key_PageUp:
        if (!onCategories) cursor = Menu.step(cursor, event.key === Qt.Key_PageDown ? page : -page, rows.length)
        return true
      case Qt.Key_Return:
      case Qt.Key_Enter:
        if (onCategories) inside = true
        else activate(rows[cursor])
        return true
      case Qt.Key_Space:
        if (!empty || !choices) return false
        if (!event.isAutoRepeat) Quickshell.execDetached(rows[cursor].run)
        return true
      case Qt.Key_Right:
        if (onCategories) inside = true
        else if (grid) cursor = Menu.step(cursor, 1, rows.length)
        else if (empty && rows[cursor]?.submenu) activate(rows[cursor])
        else return false
        return true
      case Qt.Key_Left:
        if (grid && inside && cursor % columns > 0) cursor--
        else if (!empty) return false
        else if (inside && menu === category) inside = false
        else if (menu !== "") up()
        return true
      case Qt.Key_Backspace:
        if (!empty) return false
        if (menu !== "") up()
        return true
      }
      return false
    }

    onRowIdsChanged: cursor = rows.length > 0 ? 0 : -1

    WlrLayershell.namespace: "sway-menu"

    // Terminal opacity saved by bin/opacity; 0.98 = bin/term's default.
    FileView {
      id: opacityFile

      path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/sway/terminal-opacity"
      blockLoading: true
      watchChanges: true
      onFileChanged: reload()
      printErrors: false
    }

    Process {
      running: true
      command: ["swaymsg", "-t", "get_outputs"]
      stdout: StdioCollector {
        waitForEnd: true
        onStreamFinished: win.outputsJson = text
      }
    }

    // Resume device: "0:0" without hibernation. SYS_POWER = tests' stand-in for /sys/power.
    FileView {
      id: resumeFile

      path: (Quickshell.env("SYS_POWER") || "/sys/power") + "/resume"
      blockLoading: true
      printErrors: false
    }

    // Glyph, or the app's image when the icon theme has it.
    component Icon: Item {
      id: icon

      property string glyph: ""
      property string appIcon: ""
      property int glyphSize: 19
      property int imageSize: 28
      property color color: Theme.fg
      readonly property string source: appIcon !== "" ? Quickshell.iconPath(appIcon, true) : ""

      Text {
        anchors.centerIn: parent
        visible: icon.source === ""
        textFormat: Text.PlainText
        text: icon.glyph
        color: icon.color
        font.family: Theme.font
        font.pixelSize: icon.glyphSize
      }

      Image {
        anchors.centerIn: parent
        visible: icon.source !== ""
        width: icon.imageSize
        height: icon.imageSize
        sourceSize { width: icon.imageSize * 2; height: icon.imageSize * 2 }
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        source: icon.source
      }
    }

    // onPositionChanged, not onEntered: a card that grows under a resting pointer must not move the cursor.
    component RowMouse: MouseArea {
      required property int rowIndex

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onPositionChanged: {
        if (!win.results) win.inside = true
        win.cursor = rowIndex
      }
      onClicked: win.activate(win.rows[rowIndex])
    }

    PanelCard {
      id: card

      anchors.right: undefined
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.verticalCenter: parent.verticalCenter
      // Big size: 40 apps with names on two lines and no scrolling. Held inside a small or scaled output.
      width: win.start ? 440 : Math.min(920, win.width - 40)
      height: Math.min(win.start ? 84 + win.categories.length * 54 : 804, win.height - 80)

      Item {
        id: header

        anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 20; rightMargin: 20 }
        height: 62

        Text {
          id: prompt

          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          width: 28
          horizontalAlignment: Text.AlignHCenter
          textFormat: Text.PlainText
          text: "󰍉"
          color: win.accent
          font.family: win.font
          font.pixelSize: 21
        }

        TextInput {
          id: search

          anchors { left: prompt.right; right: crumb.left; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
          focus: true
          color: win.fg
          selectionColor: win.track
          font.family: win.font
          font.pixelSize: 19
          clip: true
          Keys.onPressed: event => event.accepted = win.press(event)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: search.text === ""
            textFormat: Text.PlainText
            text: win.choices ? "Space applies, Enter applies and closes"
              : win.grid && win.inside ? "Search apps" : "Search apps and settings"
            color: win.dim
            font: search.font
          }
        }

        // Where the right column is: "Style › Terminal opacity", and how to get back.
        Text {
          id: crumb

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: win.start || win.results ? "" : [Menu.path(win.list, win.menu), win.list.find(item => item.id === win.menu)?.label ?? ""]
            .filter(part => part !== "").join(" › ") + "  ← Esc"
          color: win.dim
          font.family: win.font
          font.pixelSize: 14
        }
      }

      Rectangle {
        id: rule

        anchors { left: parent.left; right: parent.right; top: header.bottom; leftMargin: 16; rightMargin: 16 }
        height: 1
        color: win.track
      }

      // Categories: the whole card at the start, the left column once one is entered.
      ListView {
        id: side

        anchors { left: parent.left; top: rule.bottom; bottom: parent.bottom; margins: 10 }
        visible: !win.results
        width: win.start ? card.width - 20 : 210
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        model: win.categories
        currentIndex: win.start ? win.cursor : win.categories.findIndex(row => row.id === win.category)

        delegate: Rectangle {
          id: entry

          required property var modelData
          required property int index
          readonly property bool current: win.start ? index === win.cursor : modelData.id === win.category

          width: ListView.view.width
          height: win.start ? 54 : 48
          radius: 8
          color: current ? win.track : "transparent"
          // Outline = the keyboard is on this column.
          border.width: current && !win.start && !win.inside ? 1 : 0
          border.color: win.accent

          Icon {
            id: entryIcon

            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
            width: 38
            height: parent.height
            glyph: entry.modelData.icon
            glyphSize: win.start ? 25 : 19
            color: entry.current ? win.accent : win.fg
          }

          Text {
            anchors { left: entryIcon.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
            textFormat: Text.PlainText
            text: entry.modelData.label
            color: win.fg
            font.family: win.font
            font.pixelSize: win.start ? 19 : 15
          }

          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: if (win.start) win.cursor = entry.index
            onClicked: win.open(entry.modelData.id, true)
          }
        }
      }

      Rectangle {
        id: divider

        anchors { left: side.right; leftMargin: 10; top: rule.bottom; bottom: parent.bottom; topMargin: 12; bottomMargin: 12 }
        visible: !win.start && !win.results
        width: 1
        color: win.track
      }

      Item {
        id: content

        anchors { left: win.results ? parent.left : divider.right; right: parent.right; top: rule.bottom; bottom: parent.bottom; margins: 10 }
        visible: !win.start

        ListView {
          anchors.fill: parent
          visible: !win.grid
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          highlightMoveDuration: 0
          model: visible ? win.rows : []
          currentIndex: win.cursor

          delegate: Rectangle {
            id: row

            required property var modelData
            required property int index

            width: ListView.view.width
            height: win.rowHeight
            radius: 8
            color: index === win.cursor && (win.results || win.inside) ? win.track : "transparent"

            Icon {
              id: rowIcon

              anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
              width: 32
              height: parent.height
              glyph: row.modelData.icon
              appIcon: row.modelData.appIcon
            }

            Text {
              anchors { left: rowIcon.right; right: detail.left; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
              elide: Text.ElideRight
              textFormat: Text.PlainText
              text: row.modelData.label
              color: win.fg
              font.family: win.font
              font.pixelSize: 15
            }

            // Path of a search hit, the key that does the same, the submenu mark.
            Text {
              id: detail

              anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
              textFormat: Text.PlainText
              text: [row.modelData.detail, row.modelData.key, row.modelData.submenu ? "›" : ""].filter(part => part !== "").join("   ")
              color: win.dim
              font.family: win.font
              font.pixelSize: 13
            }

            RowMouse { rowIndex: row.index }
          }
        }

        GridView {
          id: appGrid

          anchors.fill: parent
          visible: win.grid
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          highlightMoveDuration: 0
          cellWidth: Math.floor(width / win.columns)
          cellHeight: 102
          model: visible ? win.rows : []
          currentIndex: win.cursor

          delegate: Rectangle {
            id: cell

            required property var modelData
            required property int index

            width: GridView.view.cellWidth - 4
            height: GridView.view.cellHeight - 4
            radius: 8
            color: index === win.cursor && win.inside ? win.track : "transparent"

            Icon {
              id: cellIcon

              anchors { top: parent.top; topMargin: 8; horizontalCenter: parent.horizontalCenter }
              width: 44
              height: 44
              glyph: cell.modelData.icon
              glyphSize: 36
              appIcon: cell.modelData.appIcon
              imageSize: 44
            }

            Text {
              anchors { left: parent.left; right: parent.right; top: cellIcon.bottom; margins: 4 }
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              maximumLineCount: 2
              elide: Text.ElideRight
              textFormat: Text.PlainText
              text: cell.modelData.label
              color: win.fg
              font.family: win.font
              font.pixelSize: 12
            }

            RowMouse { rowIndex: cell.index }
          }
        }
      }
    }
  }
}
