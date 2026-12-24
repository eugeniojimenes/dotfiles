import QtQuick
import QtTest
import "../../../../../../../sway/.config/sway/panels/menu/menu.mjs" as Menu

// menu.mjs with plain values. Run one function at a time by menu.bats.
TestCase {
  name: "menu"

  readonly property var state: ({ opacity: "0.92", profile: "balanced", hibernates: false })
  readonly property var apps: [
    { id: "firefox.desktop", name: "Firefox", icon: "firefox", generic: "Web Browser" },
    { id: "evil.desktop", name: "Evil\tapp; rm -rf ~", icon: "", generic: "" },
    { id: "org.gnome.Nautilus.desktop", name: "Files", icon: "org.gnome.Nautilus", generic: "File Manager" }
  ]

  function item(list, id) {
    return list.find(entry => entry.id === id)
  }

  function labels(rows) {
    return rows.map(row => row.label)
  }

  function test_root() {
    const list = Menu.items(state, apps)
    compare(labels(Menu.rows(list, "", "")), ["Apps", "Tools", "Capture", "Style", "Setup", "Toggle", "System"])
    verify(Menu.rows(list, "", "").every(row => row.submenu))
    compare(labels(Menu.rows(list, "tools", "")),
            ["Keybindings", "Notifications", "Clipboard history", "Clear clipboard history", "Emoji"])
    const root = Menu.rows(list, "", "")
    compare(root[0].icon, "󰀻")
    compare(root.filter(row => row.appIcon !== "").length, 0)
  }

  function test_apps() {
    const list = Menu.items(state, apps)
    const rows = Menu.rows(list, "apps", "")
    compare(labels(rows), ["Evil\tapp; rm -rf ~", "Files", "Firefox"])
    compare(rows[2].appIcon, "firefox")
    compare(rows[0].appIcon, "")
    compare(rows[0].icon, "󰣆")
    compare(rows[0].run, ["gtk-launch", "evil.desktop"])
    compare(rows[1].run, ["gtk-launch", "org.gnome.Nautilus.desktop"])
  }

  function test_actions() {
    const list = Menu.items(state, apps)
    const run = id => item(list, id).run
    compare(run("setup.bluetooth"), ["sh", "-c", "~/.config/sway/panels/bluetooth/toggle"])
    compare(run("toggle.awake"), ["sh", "-c", "~/.config/sway/bin/idle toggle"])
    compare(run("toggle.night"), ["sh", "-c", "~/.config/sway/bin/nightlight toggle"])
    compare(run("toggle.dnd"), ["sh", "-c", "~/.config/sway/bin/dnd toggle"])
    compare(run("tools.clipboard"), ["sh", "-c", "~/.config/sway/bin/clipboard pick"])
    compare(run("tools.emoji"), ["sh", "-c", "~/.config/sway/bin/emoji"])
    compare(run("tools.clear"), ["sh", "-c", "~/.config/sway/bin/clipboard clear"])
    compare(run("system.update"),
            ["sh", "-c", '~/.config/sway/bin/float "$(readlink -f ~/.config/sway/../../..)/bin/update" --pause'])
    compare(run("setup.reload"), ["swaymsg", "reload"])
  }

  function test_power_profile() {
    const list = Menu.items(state, apps)
    const rows = Menu.rows(list, "toggle.profile", "")
    compare(labels(rows), ["power-saver", "balanced", "performance"])
    compare(rows.map(row => row.icon), ["󰝦", "󰄬", "󰝦"])
    compare(rows[2].run,
            ["sh", "-c", "powerprofilesctl set performance && ~/.config/sway/bin/osd switch profile performance"])
  }

  function test_opacity() {
    const rows = Menu.rows(Menu.items(state, apps), "style.opacity", "")
    compare(labels(rows), ["100%", "99%", "98%", "97%", "96%", "94%", "92%", "88%", "85%", "80%"])
    compare(rows[6].icon, "󰄬")
    compare(rows.filter(row => row.icon === "󰄬").length, 1)
    compare(rows[9].run, ["sh", "-c", "~/.config/sway/bin/opacity 0.80"])
  }

  function test_hibernation() {
    compare(Menu.hibernates("259:2\n"), true)
    compare(Menu.hibernates("0:0\n"), false)
    compare(Menu.hibernates(""), false)
    const plain = Menu.rows(Menu.items(state, apps), "system", "")
    compare(item(plain, "system.suspend").run, ["systemctl", "suspend"])
    compare(item(plain, "system.hibernate"), undefined)
    const sleeps = Menu.rows(Menu.items({ opacity: "0.92", profile: "balanced", hibernates: true }, apps), "system", "")
    compare(item(sleeps, "system.suspend").run, ["systemctl", "suspend-then-hibernate"])
    compare(item(sleeps, "system.hibernate").run, ["systemctl", "hibernate"])
  }

  function test_hdr() {
    const capable = '[{"name":"DP-1","hdr":false,"features":{"hdr":true}}]'
    compare(Menu.hdrCapable(capable), true)
    compare(Menu.hdrCapable('[{"name":"eDP-1","hdr":false,"features":{"hdr":false}}]'), false)
    compare(Menu.hdrCapable(""), false)
    compare(Menu.hdrCapable("not json"), false)
    compare(item(Menu.rows(Menu.items(state, apps), "toggle", ""), "toggle.hdr"), undefined)
    const rows = Menu.rows(Menu.items({ opacity: "0.92", profile: "balanced", hibernates: false, hdr: true }, apps), "toggle", "")
    compare(item(rows, "toggle.hdr").run, ["sh", "-c", "~/.config/sway/bin/hdr toggle"])
  }

  function test_search() {
    const list = Menu.items(state, apps)
    // From the root: every level, each hit with its path; apps found by name and by generic name.
    const shots = Menu.rows(list, "", "screensh")
    compare(labels(shots), ["Screenshot (area)", "Screenshot (screen)"])
    compare(shots[0].detail, "Capture")
    compare(labels(Menu.rows(list, "", "fire")), ["Firefox"])
    compare(Menu.rows(list, "", "fire")[0].detail, "Apps")
    compare(labels(Menu.rows(list, "", "browser")), ["Firefox"])
    // Every word must match; case does not matter.
    compare(labels(Menu.rows(list, "", "RECORD mic")), ["Record area with microphone", "Record screen with microphone"])
    compare(Menu.rows(list, "", "zzz").length, 0)
    // Full path of a deeper hit, none for a category.
    compare(item(Menu.rows(list, "", "opacity"), "style.opacity").detail, "Style")
    compare(item(Menu.rows(list, "", "92"), "style.opacity.0.92").detail, "Style › Terminal opacity")
    compare(item(Menu.rows(list, "", "style"), "style").detail, "")
    // Better match first: label start before a word start before anywhere.
    compare(labels(Menu.rows(list, "", "lock")).slice(0, 1), ["Lock"])
    // A category that only holds the text ("Capture") never beats an entry that starts with it.
    compare(labels(Menu.rows(list, "", "re")).slice(0, 2), ["Record area", "Record area with microphone"])
    // What loses work comes after every hit that matches as well, and is still found by a longer search.
    compare(labels(Menu.rows(list, "", "re")).slice(0, 6),
            ["Record area", "Record area with microphone", "Record screen", "Record screen with microphone",
             "Reload Sway", "Reboot"])
    compare(labels(Menu.rows(list, "", "cl")).slice(0, 2), ["Clipboard history", "Clear clipboard history"])
    compare(labels(Menu.rows(list, "", "po")).slice(0, 4), ["Power", "Power profile", "power-saver", "Power off"])
    compare(labels(Menu.rows(list, "", "reb")), ["Reboot"])
    // Same match: the category before the entries below it.
    compare(labels(Menu.rows(list, "", "s")).slice(0, 3), ["Setup", "Style", "System"])
    // Inside Apps only the apps.
    compare(labels(Menu.rows(list, "apps", "fi")), ["Files", "Firefox"])
    compare(Menu.rows(list, "apps", "screen").length, 0)
  }

  // Every binding in config.d (read from disk, see menu.bats) that runs the same command as an entry is the entry's
  // key, and no entry shows a key the config does not have.
  function test_keys() {
    const names = { "$mod": "Super", comma: ",", period: ".", space: "Space" }
    const bound = {}
    for (const file of ["30-apps", "60-media", "70-session"]) {
      const request = new XMLHttpRequest()
      request.open("GET", Qt.resolvedUrl("../../../../../../../sway/.config/sway/config.d/" + file), false)
      request.send()
      verify(request.responseText !== "", file)
      for (const line of request.responseText.split("\n")) {
        const match = line.match(/^bindsym (?:--\S+ )*(\S+) (?:exec )?(.+)$/)
        if (!match) continue
        const command = match[2].replace("$lock", "$dir/panels/lock/lock").replace("$dir", "~/.config/sway")
        const key = match[1].split("+").map(part => names[part] ?? (part.length === 1 ? part.toUpperCase() : part)).join(" ")
        if (!(command in bound)) bound[command] = key
      }
    }
    const command = entry => entry.run[0] === "sh" ? entry.run[2] : entry.run.slice(1).join(" ")
    let shown = 0
    for (const entry of Menu.items(state, apps).filter(entry => entry.run)) {
      compare(entry.key ?? "", bound[command(entry)] ?? "", entry.label)
      if (entry.key) shown++
    }
    verify(shown > 10)
  }

  function test_choices() {
    const list = Menu.items(state, apps)
    verify(Menu.rows(list, "style.opacity", "").every(row => row.choice))
    verify(Menu.rows(list, "toggle.profile", "").every(row => row.choice))
    compare(list.filter(entry => entry.choice).length, 13)
  }

  function test_back() {
    const list = Menu.items(state, apps)
    compare(Menu.parentOf(list, "style.opacity"), "style")
    compare(Menu.parentOf(list, "style"), "")
    compare(Menu.path(list, "style.opacity.0.92"), "Style › Terminal opacity")
    compare(Menu.path(list, "style"), "")
    compare(Menu.category(list, "style.opacity"), "style")
    compare(Menu.category(list, "style"), "style")
    compare(Menu.category(list, ""), "")
  }

  function test_step() {
    compare(Menu.step(0, 1, 3), 1)
    compare(Menu.step(2, 1, 3), 2)
    compare(Menu.step(0, -1, 3), 0)
    compare(Menu.step(0, 11, 3), 2)
    compare(Menu.step(0, 1, 0), -1)
    // 9 cells in lines of 4: 0-3, 4-7, 8.
    compare(Menu.lineStep(1, 1, 4, 9), 5)
    compare(Menu.lineStep(5, -1, 4, 9), 1)
    compare(Menu.lineStep(1, -1, 4, 9), 1)
    compare(Menu.lineStep(6, 1, 4, 9), 8)
    compare(Menu.lineStep(8, 1, 4, 9), 8)
    compare(Menu.lineStep(0, 1, 4, 0), -1)
  }
}
