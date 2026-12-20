# HDR

Files: `sway/.config/sway/bin/hdr`, listed under Toggle in `sway/.config/sway/panels/menu/menu.mjs` (read by `sway/.config/sway/panels/menu.qml`), shown by the bar's toggle icons (`sway/.config/sway/panels/bar/Bar.qml`).

## Purpose

Sway turns HDR on only when told to, per output, and has no automatic switch for HDR video. `hdr toggle` turns it on or off on every output that can do HDR with the running renderer, which takes an HDR monitor and the Vulkan renderer. Only the desktop has both, so the notebook never shows the menu entry or the bar icon. mpv then sends HDR video to the monitor as HDR (see `docs/mpv.md`).

## Acceptance criteria

1. `hdr toggle` while off turns HDR on for every output whose `features.hdr` is true in Sway's IPC, and leaves the others alone. The bar sees the change through Sway's `output` event. Test: `tests/unit/sway/.config/sway/bin/hdr.bats: "toggle when off: HDR on for every capable output"`
2. `hdr toggle` while on turns HDR off on all of them. Test: `tests/unit/sway/.config/sway/bin/hdr.bats: "toggle when on: HDR off on every capable output"`
3. `hdr toggle` with no capable output says so, switches nothing and exits 1. Test: `tests/unit/sway/.config/sway/bin/hdr.bats: "toggle with no capable output: says so, exit 1, nothing switched"`
4. `hdr status` prints the JSON the bar reads: an HDR icon with class `on` while on, empty text otherwise. Test: `tests/unit/sway/.config/sway/bin/hdr.bats: "status: icon only while on"`
5. `hdr` with no argument prints the usage and exits 2. Test: `tests/unit/sway/.config/sway/bin/hdr.bats: "no argument: usage, exit 2"`
6. Toggle › HDR is in the menu only when some output can do HDR, and runs `hdr toggle`. Test: `tests/unit/sway/.config/sway/panels/menu/menu.bats: "hdr: Toggle › HDR only when some output can do HDR, runs hdr toggle"`
7. On the desktop, Toggle › HDR switches the ASUS to HDR and back, the bar icon follows, and an HDR video in mpv shows brighter highlights than with HDR off. Test: manual
