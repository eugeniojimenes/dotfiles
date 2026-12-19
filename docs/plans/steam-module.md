# Drop the steam module if nothing needs it

Status: not started. Written 2026-12-18 on desk-nixos, before Steam was installed there.

## Why

The `steam` module holds two launchers in `steam/.local/share/applications/`: `steam.desktop` and one for Sid Meier's Civilization VI. They came from Omarchy (commit `0da42d7`, 2025-09-19), and the commit message gives no reason. Compared with the launchers Steam and its NixOS package write, the only change is `env -u SDL_VIDEODRIVER` in front of every command. Omarchy sets `SDL_VIDEODRIVER=wayland` for the session, which most likely kept Steam or the game from starting. Nothing in this repo sets that variable, and it is unset in the Sway session on desk-nixos, so the change probably does nothing on NixOS.

The module also has a cost. When `~/.local/share/applications` does not exist at the first stow, stow links the whole folder to the module, and every launcher or `mimeapps.list` that a program writes there lands inside the repo. That happened on desk-nixos and was fixed by hand. The `mkdir -p` before the first stow in the README and `AGENTS.md` does not list that folder.

Without the module, `steam.desktop` comes from the NixOS package and Steam writes the game launcher when the game is installed.

## Test, on each machine

On desk-nixos after Steam and Civilization VI are installed, and on loc-nixos:

1. Check that `echo $SDL_VIDEODRIVER` prints nothing in the Sway session.
2. On loc-nixos, check that `~/.local/share/applications` is a real folder and not a link into the repo (`readlink ~/.local/share/applications` prints nothing). If it is a link, move the files that are not from the module out of the repo first.
3. Run `stow -D steam` from `~/dotfiles`.
4. Start Steam from the menu, then Civilization VI from the menu (if Steam did not write a launcher, use "Add to application menu" in the game's settings). On loc-nixos keep `prime-run %command%` in the game's launch options.

## Result

- Both start on both machines: delete `steam/`, then drop `steam` from the stow command and the module list in `README.md` and `README-pt-br.md`, and from the module list in `AGENTS.md`. Delete this plan in the same commit.
- Either fails: run `stow steam` again, keep the module, write the reason in the module's README line, and add `~/.local/share/applications` to the `mkdir -p` before the first stow in both READMEs, `AGENTS.md` and the `new-host` skill. Delete this plan in the same commit.
