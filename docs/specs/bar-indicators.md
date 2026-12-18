# Bar indicators

Files: `sway/.config/sway/bin/indicator`, run by the `custom/<name>`, `custom/<name>-off`, `custom/<name>-pad` and `custom/<name>-on-pad` modules of `group/indicators-pad` in `sway/.config/sway/apps/waybar.jsonc`, styled in `sway/.config/sway/apps/waybar.css`. State comes from `bin/dnd modes` and the `status` of `bin/idle`, `bin/nightlight` and `bin/record`.

## Purpose

Do not disturb, stay awake, night light and screen recording each get an icon left of the clock. An icon shows while its toggle is on, so the bar stays empty when nothing is on. With the pointer over the clock or the icons, the toggles that are off slide out to the left, dimmed, so any of them is one click away without the menu. The icons that are on stay next to the clock. The tooltip says what a click does, not the state. HDR shows there too while it is on, without an off icon, because only the desktop can turn it on.

## Acceptance criteria

1. `indicator NAME on` prints the icon with class `on` and the tooltip of what a click does while NAME is on, and empty text while it is off. Test: `tests/unit/sway/.config/sway/bin/indicator.bats: "on module: icon with class on and the click's action while on, empty while off"`
2. `indicator NAME off` prints the icon with class `off` and its tooltip while NAME is off, and empty text while it is on. Test: `tests/unit/sway/.config/sway/bin/indicator.bats: "off module: icon with class off and the click's action while off, empty while on"`
3. Do not disturb reads the daemon's mode list, so it shows as on while a recording or a screen share hides the bell's DND state. Test: `tests/unit/sway/.config/sway/bin/indicator.bats: "dnd: on from the daemon's mode list, also while recording hides the bell's dnd class"`
4. A daemon that is down or a script that prints no JSON counts as off, and the output is still JSON for waybar. Test: `tests/unit/sway/.config/sway/bin/indicator.bats: "daemon or script down: counts as off, output still JSON"`
5. An unknown name or state prints the usage and exits 2. Test: `tests/unit/sway/.config/sway/bin/indicator.bats: "unknown name or state: usage, exit 2"`
6. `dnd modes` prints the daemon's mode list and does not poke waybar. Test: `tests/unit/sway/.config/sway/bin/dnd.bats: "modes: the daemon's mode list, never pokes waybar"`
7. With nothing on, only the clock shows. Hovering the clock reveals the four off icons, dimmed, to its left, and the clock does not move. A click on one turns it on (recording asks for an area first), its icon stays next to the clock in colour, and a click on it turns it off again. The clock does not move when an icon turns on or off, or when the off icons slide out. Test: manual
