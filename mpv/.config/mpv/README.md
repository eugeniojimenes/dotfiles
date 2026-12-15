# MPV Setup

UI = [uosc](https://github.com/tomasklaen/uosc) by tomasklaen.

Omarchy 4.6 (migration `1794774234`) swapped mpv for Omaview as default player: drops its own `mpv.desktop` copy and `mpv-mpris`, points `video/*` at `omaview.desktop`, hides `mpv` in the launcher via root-owned `default/omarchy/launcher.hides`. mpv package stays (Omarchy video wallpapers use it). It ships **no mpv config**, so nothing here layers over an Omarchy default and no migration ever rewrites these files. This module is entirely ours.

## Tracked here

- `mpv.conf`. HDR passthrough plus hardware decode. `vo=gpu-next` sends source colorspace to Hyprland (`target-colorspace-hint=yes`, `target-colorspace-hint-mode=source`); with `render.cm_auto_hdr = 1` in `hypr/.config/hypr/looknfeel.lua` monitor switches to HDR only for HDR video in fullscreen. Windowed or SDR video stays SDR. Hyprland wiki: `cm_auto_hdr` needs `hint-mode=source` on mpv > 0.40. `hwdec=auto-safe` = VAAPI, 4K HEVC 10-bit otherwise decodes on CPU. Replaces old `vo=gpu` + `target-colorspace-hint=no` workaround (Hyprland discussion 12829), which tone-mapped everything to SDR. `autocrop.lua` = script shipped by mpv package, loaded by path (no symlink out of repo). Crops black bars burned into frame (2.39:1 film in 16:9 file, pillarboxed and letterboxed on 21:9). Manual only (`autocrop-auto=no`), `C` (Shift+c) crops at current frame, again undoes: one-shot auto run at 4s hits dark intros and crops nothing. Detection runs 3s (`autocrop-detect_seconds=3`, default 1): cropdetect keeps largest area seen, so longer window catches a bright edge-to-edge frame, 1s on a dark scene cut sides (E01 at 2:00 read 3318 px wide of 3840). Toggles hwdec off those 3s, HDR unaffected. Ashyni `dynamic-crop.lua` rejected: unmaintained since 2024, needs `*-copy` hwdec, open issue on tone mapping with `gpu-next` + Dolby Vision.
- `~/.local/share/applications/mpv-player.desktop`. Hides list matches by desktop id, no user override, so a copy named `mpv.desktop` stays hidden. Different id shows in launcher. Video defaults stay on `mpv.desktop` (from mpv package) in machine-local `~/.config/mimeapps.list`: `xdg-mime default mpv.desktop video/mp4` etc. on fresh machine.

## Not tracked

`scripts/`, `fonts/`, `script-opts/`, `.uosc-backup/` are gitignored.

uosc tree = ~18 MB, ~17 MB of it three prebuilt `ziggy` binaries (Linux, macOS, Windows `.exe`),
no checksum, no provenance. Not for a public repo, and two of three never run on this machine.

`script-opts/uosc.conf` left too: ours held zero customizations, just upstream's stock default
one version behind. Tracking it only froze a stale default. Track it again if a setting actually
changes.

## Install uosc on fresh machine

**Stow first, then install.** Order matters: the installer runs `mkdir -p ~/.config/mpv`, and a
real directory there blocks the directory symlink stow needs. Stow first and `~/.config/mpv`
is already a symlink into this repo, so everything the installer writes lands in the gitignored
paths above and stays out of git.

```sh
stow mpv
curl -fsSL https://raw.githubusercontent.com/tomasklaen/uosc/HEAD/installers/unix.sh | bash
```

The installer writes `scripts/uosc`, `fonts/uosc_icons.otf`, `fonts/uosc_textures.ttf`, and a
current `script-opts/uosc.conf`. It only downloads that conf when the file is absent, so a
tracked one would win.

AUR alternative:

```sh
yay -S mpv-uosc
```

Installs to `/usr/share/mpv/`, needs symlinks into `~/.config/mpv/` to take effect. Prefer the
installer: a symlink inside a stowed module pointing outside the repo is exactly what `CLAUDE.md`
warns against. Do not use `mpv-uosc-git`, untouched upstream since 2024-02.

## Update uosc

uosc updates itself. Open its menu in mpv (right click, or `menu` key), pick **Update uosc**.
`main.lua` binds it to `script-binding uosc/update`, so a keybind works too:

```
Ctrl+u script-binding uosc/update
```

Updater shells out to the same `installers/unix.sh` a fresh install uses, with `MPV_CONFIG_DIR`
set to mpv's own config dir. Needs `curl` and `unzip` on PATH. Curl line above is equivalent.
Restart mpv after.

Everything it writes lands in gitignored paths, so an update never dirties `git status`.
Upstream notes the self-updater does not work on macOS; irrelevant here.

Running version: `uosc_version` at the top of `scripts/uosc/main.lua`, or the `uosc-version`
script message.

The installer only downloads `script-opts/uosc.conf` when absent, so ours never refreshes. To
pick up new defaults after a big upgrade, delete it and re-run.
