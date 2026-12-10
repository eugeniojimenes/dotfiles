# CLAUDE.md

Guidance for Claude Code (claude.ai/code) in this repo.

## What this repo is

Personal dotfiles for Arch/Omarchy, managed with **GNU Stow**. Each top-level dir = Stow module: `alacritty`, `bash`, `claude-code`, `git`, `hypr`, `lazyvim`, `local-bin`, `mise`, `mpv`, `omp`, `opencode`, `rubocop`, `steam`, `tmux`.

Stow symlinks module contents into `$HOME`, mirroring dir structure. `hypr/.config/hypr/hyprland.lua` becomes `~/.config/hypr/hyprland.lua`.

## Common commands

```sh
# Apply a module (run from repo root ~/dotfiles)
stow <module>          # e.g. stow hypr

# Remove a module's symlinks
stow -D <module>       # e.g. stow -D hypr

# After stowing mise, install declared tool versions
mise install
```

## Architecture: Omarchy layering pattern

**DO NOT EDIT OMARCHY DEFAULTS DIRECTLY.** Pattern everywhere in repo:

1. Omarchy defaults in `$OMARCHY_PATH/default/` (`/usr/share/omarchy` since Omarchy 4; `~/.local/share/omarchy` now symlink to it). Load first, never edit.
2. User overrides in this repo, sourced/applied **after** defaults, overwriting what needs change.

Applies to:
- **Hyprland** (`hypr/.config/hypr/`): **Lua since Omarchy 4**. Hyprland 0.56 loads `hyprland.lua` over `hyprland.conf`, so old hyprlang files dead, removed. `hyprland.lua` bootstraps Omarchy Lua module path, `require`s `default.hypr.omarchy`, then local overrides: `monitors.lua`, `input.lua`, `bindings.lua`, `looknfeel.lua`, `autostart.lua`. Lua overrides = *only* files this module carries. Customize only there.
  - **`input.lua` sets no `kb_layout`/`kb_variant`, on purpose.** Omarchy's `default/hypr/input.lua` reads `/etc/vconsole.conf`, derives both from `XKBLAYOUT`/`XKBVARIANT`, so per-machine layout already solved by platform: `localectl set-x11-keymap` per machine, nothing in repo. Desktop = us/intl, notebook = plain `br` (built-in ABNT2). `abnt2` = XKB model, not `br` variant; base `br` already ABNT2, and `abnt2` as variant compiles to byte-identical symbols, only relabels keymap: works while stating something false. Dead `input.conf.bkp` carrying it deleted. Don't reintroduce hostname or chassis branch here, vconsole already is the machine-local seam. External US keyboards = per-device `hl.device({ name, kb_layout = "us", kb_variant = "intl" })` list in `input.lua`, not a `br,us` group: no toggle per keyboard swap, and Omarchy 4.5 binds Alt + Space (old `grp:alt_space_toggle`) to dictation. Inert on desktop, same values as its vconsole. Names from `hyprctl devices`: base name plus numbered twin carry keys. One line per `hl.device` call, `dotfiles-doctor` greps `^\s*kb_layout` for a hardcoded global layout. Doctor cedilla gate reads per-device variants too. Six settings file used to carry (`repeat_rate`, `scroll_factor`, both `o.window` scroll rules) were byte-identical to Omarchy defaults, dropped, same reasoning that removed `hyprsunset.conf`.
  - **Standalone hyprlang configs: `xdph.conf`, `hyprsunset.conf`.** Two others gone, each for own reason. Check before re-adding any:
    - `hypridle.conf`, `hyprlock.conf`: **`hypridle` and `hyprlock` not installed under Omarchy 4.** Idle and lock moved to `omarchy-shell` (`omarchy-system-lock` runs `omarchy-shell lock lock`; lock UI = `/usr/share/omarchy/shell/plugins/lock/LockView.qml`). Both files configured daemons that don't exist, so their idle/lock policy never in force. Change lock behaviour through `omarchy-shell`, not by re-adding these.
    - `hyprsunset.conf`: back, now with genuine difference. Omarchy's shipped copy (`/usr/share/omarchy/config/hypr/`) = identity only; old copy here was byte-identical, deleted. Current one schedules neutral at 07:00, 5500K at 19:00 (4000K read too yellow, sensitive eyes). Needs `o.launch_on_start("hyprsunset")` in `autostart.lua`, nothing else starts it at login. Omarchy hardcodes 4000K in `omarchy-toggle-nightlight` and the shell nightlight service (bar indicator click); the menu toggle is overridden to 5500K in machine-local `~/.config/omarchy/extensions/omarchy-menu.jsonc`, untracked. Restart with `omarchy-restart-hyprsunset` after editing.
    - `xdph.conf`: **not layered, no default when file absent.** xdph hardcodes one path, `$XDG_CONFIG_HOME/hypr/xdph.conf`, opened with `allowMissingConfig`, never reads `/usr/share/omarchy/config/hypr/xdph.conf`. That copy = seed for `/etc/skel` only: fresh user gets it, this repo's stow symlink then replaces it. Deleting file here falls back to xdph's compiled defaults, not Omarchy's values, silently. Omarchy's `allow_token_by_default` and `custom_picker_binary` sat inert until file came back. Every value spelled out in full, nothing merges.
      - `cursor_mode = 2` (EMBEDDED) = reason file is back. xdph advertises HIDDEN + EMBEDDED only, never METADATA; `SSession::cursorMode` starts HIDDEN, config default `0` = no override. Client asking METADATA falls back to session default. WebRTC apps (Chrome, Slack) send no `cursor_mode`, so shares went out cursorless; OBS asks EMBEDDED explicitly, hence cursor there only. Forcing default to EMBEDDED covers every client, explicit HIDDEN still wins.
      - Portal reads config at startup only. `systemctl --user restart xdg-desktop-portal-hyprland.service` after editing.
  - Two APIs: `hl.*` = raw Hyprland (`hl.config`, `hl.monitor`, `hl.env`, `hl.bind`, `hl.unbind`, `hl.dsp.*`); `o.*` = Omarchy sugar (`o.bind`, `o.window`, `o.launch_on_start`) defined in `$OMARCHY_PATH/default/hypr/helpers.lua`. Editor stubs at `/usr/share/hypr/stubs` (wired by `.luarc.json`).
  - Overrides load *after* defaults, but keybind not override: second `o.bind` on claimed key adds duplicate. **`hl.unbind("...")` first, then rebind.**
  - **Per-monitor workspaces (Omarchy 4.5) turned off in `bindings.lua`.** `default/hypr/monitor-workspaces.lua` gives each monitor a block of ten ids (11-20 for second monitor) and the bar labels slots, so a workspace landing in the wrong block becomes a "guest" only reachable by clicking. No setting disables it. Override = rebind `SUPER [+ SHIFT [+ ALT]] + code:10..19` and `SUPER + SHIFT + ALT + arrows` to raw `hl.dsp.*`, stub `o.workspaces.reconcile` (Hyprland start/reload/monitor events) and `o.workspaces.focus` (bar click), delete `~/.local/state/omarchy/monitor-workspaces` so bar falls back to one shared 1-10 row. Depends on those names: after `omarchy update`, check `monitor-workspaces.lua` still exports them.
  - To cancel Omarchy *window rule*, remove tag it keyed on. Not rebind, not relaunch under different app-id. Omarchy tags window (`+floating-window`) then matches float/center/size rules on that tag; rule-applied tags dynamic (`*` in `hyprctl clients`) and re-evaluated, so override like `o.window("org.omarchy.btop", { tag = "-floating-window" })` in `looknfeel.lua` un-matches them. Hyprland has no "unfloat" rule, and custom app-id would dodge every *other* rule Omarchy keys on real one.
- **Bash** (`bash/.bashrc`): resolves `OMARCHY_PATH` (honouring `/etc/omarchy.conf`), sources `$OMARCHY_PATH/default/bash/rc`; local additions follow.

**LazyVim is exception**: no source-then-override. Omarchy Neovim config ships as separate pacman package (`omarchy-nvim`, installs to `/usr/share/omarchy-nvim/config/`), nothing to `source` from Lua. Omarchy files **vendored as real files** in `lazyvim/.config/nvim/`: `lua/plugins/all-omarchy-themes.lua`, `lua/plugins/lualine-transparent.lua`, `plugin/after/transparency.lua`. Refresh by diffing `/usr/share/omarchy-nvim/config/`, never by symlinking to it (root-owned, path already moved once).

**Never point file inside stowed module at path outside repo.** Modules stowed at dir level, so Omarchy migrations (`sed -i`, `cp` against `~/.config/...`) resolve through dir symlink and edit this repo's real files. Intended, shows in `git status` after update. *File*-level symlink escaping repo breaks that: migrations guarded by `[[ -f ... ]]`, false for dangling link, so update skipped silently and machines drift. `lua/plugins/theme.lua` shows alternative: resolve path at runtime.

## Public repo: no secrets

**IMPORTANT:** This repo is **public**. Never add tokens, API keys, passwords, private SSH/GPG keys, any personal credential to any file here. If a config needs a secret (e.g. env var), reference it by variable name only, set the value outside this repo.

**No employer detail either.** Not company name, internal tool and repo names, internal paths, engine or service names, marketplace names. A comment explaining *why* a workaround exists needs no proper noun: "a work CLI hardcodes `asdf` calls" carries the same reasoning as naming the tool. Applies to code comments, this file, any `.md` here.

### History rewrites

Done once, 2026-08-20: employer name and internal tool names had reached 7 commits (tip of `develop`, two days old). Scrubbed with `git filter-repo --replace-text` plus `--invert-paths --path claude-code/.claude/settings.json`, force-pushed to both remotes. Every commit from `a5c3a3a` onward got new SHA; the 250 before untouched.

If it happens again:

```sh
# from a backup first: git bundle create ~/dotfiles-backup.bundle --all
git filter-repo --force --refs develop --replace-text expressions.txt
git push --force-with-lease origin develop
```

`--refs develop` keeps rewrite off other branches and stops filter-repo dropping `origin` remote (two push URLs, GitHub and GitLab mirror; both need the force push). Force push erases nothing: old commits stay reachable by SHA on GitHub until it GCs, so ask GitHub Support to purge cached views when the leak actually matters.

## Writing style: docs and comments

Applies to every `.md` here (**this file included**) and every code comment.

- **Compress.** caveman skill, level `full`: drop articles, filler, hedging, pleasantries. Fragments fine. Short synonyms. Prefer `=` and `:` over spelled-out copulas. All technical substance stays, only fluff goes. Never touch code blocks, command lines, API names, error strings, option names.
- **No em-dashes.** Colon, period, comma or parentheses instead. Same for ` -- ` used as a pause in a comment. A literal `--` inside a command is argument syntax, leave it: `mise exec -- bundle exec rubocop` breaks if reflowed.
- **No AI tells.** Drop "moreover", "furthermore", "additionally", "however", "it is worth noting". No one-line dramatic pauses. No filler adjectives ("crucial", "robust", "seamless", "comprehensive"), no "leverage" where "use" works.
- **Comments wrap at ~120, not 80.** Matches `colorcolumn = "120"` in `lazyvim/.config/nvim/lua/config/options.lua`. Code comments only. Markdown prose stays unwrapped, one line per paragraph, editor soft-wraps it.
- `README-pt-br.md` compresses the style, not the language. Portuguese articles carry grammar English ones do not, so its ratio is lower on purpose. Technical terms, code and CLI stay verbatim, untranslated.

One exception: `claude-code/.claude/` is prompt text, not documentation. Its skills use the em-dash as list separator the model reads, so rewording changes behaviour. Left as is, excluded from sweep.

Sweep before committing. Pattern is `\x{2014}` rather than literal em-dash so command does not match its own definition here:

```sh
git ls-files -z ':!claude-code/.claude' | xargs -0 grep -nP '\x{2014}'
```

Commit messages separate, see [Commit style](#commit-style) below.

## Commit style

Default branch = `develop` (not `main`/`master`).

Conventional Commits enforced via commit template (`git/.gitmessage`):

```
<type>(<scope>): <short summary>
```

Types: `build|chore|ci|docs|feat|fix|perf|refactor|style|test`

Examples from repo history:
```
feat(hypr): change browser keybind to brave
feat(lazyvim): rust develop
fix(lazyvim): treesitter identation bug in ruby
refactor(rubocop): consolidate into stow module and update configs
feat(tmux): migrate to XDG config path and add session persistence
docs(readme): update tmux install instructions for XDG path
```

## Key module notes

- **git**: work identity conditional, `[includeIf "gitdir:~/*-workspace/"]` at bottom of `.gitconfig`. Glob on purpose: matches the work checkout dir without naming the employer, which a literal path would. Target `~/.gitconfig-work` = symlink into `~/.private` (payload `gitwork`, ciphertext `gitconfig-work.age`), so work email never lands here. Missing target is not an error, git skips an include whose path does not exist, so a machine with no `~/.private` unlocked just falls through to the personal `[user]`. Same reasoning as `settings.json` in **claude-code** below.
- **alacritty**: not Omarchy 4 default. Quattro ships **foot**, installs `~/.local/share/applications/foot.desktop`, which `xdg-terminal-exec` picks. Every Omarchy launcher (`omarchy-launch-terminal`, `omarchy-launch-tui`) goes through it, so whole session silently moves to foot's `~/.config/foot/foot.ini` (font size 9). Reclaim with `omarchy-default-terminal alacritty`, which writes `~/.config/xdg-terminals.list`. That file machine-local and untracked; re-run command on fresh machine. Kept over foot and Kitty because tabs, splits and persistence come from tmux here, so native ones add nothing.
- **lazyvim** (`lazyvim/.config/nvim/`): LazyVim-based Neovim config. Plugin specs in `lua/plugins/`. Lock file `lazy-lock.json`.
- **mise** (`mise/.config/mise/config.toml`): Node 22, Python 3.11, Ruby 3.4, Rust (latest), uv (latest). Run `mise install` after stowing.
- **local-bin** (`local-bin/.local/bin/`): personal scripts on `PATH`. Two: `asdf`, shim forwarding to mise because a work CLI hardcodes `asdf` calls and has no mise backend; `dotfiles-doctor`, read-only health check for fresh install or post-`omarchy update` machine, `--fix` applies safe repairs. Stow links this module **file by file**, not as dir: `~/.local/bin` already holds unrelated real files, including 115 MB `mise` binary and mise-generated shims, none belonging in repo. Opposite of tmux rule above, deliberate: nothing runs migrations against `~/.local/bin`, so no `sed -i` to resolve through dir link.

  `dotfiles-doctor` detail. Module list = dirs in repo root, no hardcoded list, new module covered free. Stow state from `stow -n -v <mod>`, three signals, verified against stow 2.4.1, none documented: rc 0 + no output = linked; rc 0 + `LINK:` lines = not linked; rc 1 + `WARNING! ... conflicts` = real file where symlink belongs, exactly the drift an Omarchy migration leaves. Conflicts never auto-fixed, file may hold changes worth keeping. Repo root resolved via `readlink -f "$0"`, so script works stowed or straight out of fresh clone. Checks stop at stow, pacman, mise (including `postinstall` Neovim hosts, which fail silently), external installs (TPM, uosc, lazy plugins), machine-local files (`~/.claude/settings.json`, `~/.config/xdg-terminals.list`, Omarchy default browser, image mime defaults). Browser: `SUPER + B` goes through `omarchy launch browser`, so Omarchy's default decides, and fresh install = chromium. Fix = `omarchy-default-browser brave`. Images must open in `imv-dir.desktop` (ships with `imv`, opens clicked file plus its dir so next/prev work); Omarchy maps them to `imv.desktop`, which gets only the clicked file. Fixed in `~/.config/mimeapps.list` via `xdg-mime default`, never by editing `imv.desktop`: migrations re-run `omarchy-refresh-applications`, which copies Omarchy launchers over `~/.local/share/applications`. `mimeapps.list` itself not tracked, apps rewrite it constantly. No repo-hygiene checks on purpose: `git status` after `omarchy update` is a diff to read, not pass/fail. Cedilla check: `<dead_acute> <c>` must map to ç in `xkbcli compile-compose` output, the effective table fcitx5 and terminals use. Fix = two-line override at end of machine-local `~/.XCompose` (later definition beats system Compose pulled in by `include "%L"`). Old fix sed-patched `/usr/share/X11/locale/en_US.UTF-8/Compose`; dropped because `libx11` owns that file and every update restored it (1.8.14 did, 2026-11-11). `~/.XCompose` untracked on purpose: Omarchy seeds it with git name and email. Capture xkbcli output before `grep -q`: early exit SIGPIPEs xkbcli and `pipefail` inverts the result. Gated on `intl` in global `kb_variant` or any keyboard's variant (`hyprctl devices`): built-in ABNT2 has real ç key on `<AC10>` and skips, but a per-device us/intl external keyboard reaches `dead_acute` and still needs it. Report-only: repair edits a file outside repo. `mise ls --missing` lists Omarchy 4.5 lazy tools (`(lazy)`, from `/etc/mise/conf.d/omarchy-tools.toml`) too; filtered, they install on first use.

  Second guard, `input` section: live `kb_layout`/`kb_variant` vs `/etc/vconsole.conf`. Omarchy's vconsole read is code, not documented interface (manual says hardcode in `input.lua`), and 4.0.0.alpha churns; omarchy issue #6878 is that seam failing. Accepts the `us,`/`,` prefix Omarchy prepends for non-Latin layouts, and stands down when `input.lua` sets `kb_layout` itself, so reverting to the manual's way costs no false alarm.

  Third, `omarchy-launch-docker-tui`, in `packages`: presence only, guarding the wrapper `tmux-sys-tools.sh` calls. Deliberately not a socket or group check. Omarchy 4 leaves users out of the root-equivalent docker group (upstream PR #8056), so unreachable `/var/run/docker.sock` = healthy default, and testing it would FAIL a correct machine. Wrapper already answers that for both policies. Seam is an undocumented Omarchy internal, `omarchy:hidden=true` in its own metadata, on a churning 4.0.0.alpha: a rename leaves the docker window dying at launch with nothing to read.
- **tmux**: needs TPM at `~/.local/share/tmux/plugins/tpm`, *not* under `~/.config/tmux`, which must hold only `tmux.conf` so stow links it as dir (see migration warning above; this module drifted out of repo once from file-level link). Path set via `TMUX_PLUGIN_MANAGER_PATH` at bottom of `tmux.conf`. After stowing, install plugins inside tmux with `prefix + I`. Every binding carries `-N "description"`, matching Omarchy's own `tmux.conf`. That text is what `prefix + ?` and `omarchy-menu-tmux-keybindings` render, so new binding without one shows as raw tmux command. Persistence = tmux-resurrect **only, hand-driven**: `prefix + Ctrl-s` saves, `prefix + Ctrl-r` restores, nothing on timer. tmux-continuum removed on purpose. With auto-restore off its auto-save was destructive: empty server opened after reboot would overwrite the snapshot you wanted five minutes later. Don't re-add it, and don't add `%if` server-gating in `tmux.conf`: since no server saves unless asked, start order no longer matters and extra servers from `hypr/.config/hypr/tmux-launch.sh` (`iso-<pid>`) and `hypr/.config/hypr/tmux-sys-tools.sh` (btop + Docker TUI on socket `sys-tools`) need no coordination. sys-tools server = viewer, not workspace: at creation sets `pane-exited` hook to `kill-server`, so quitting either TUI closes whole thing, and unbinds `C-s`/`C-r` because resurrect loaded there too and saves to one directory for every server, so a stray save there would overwrite primary's snapshot. `@resurrect-processes` is `'false'` (sentinel checked by `restore_pane_processes_enabled()`, not a list), so restore rebuilds sessions, windows, layouts, cwds, pane contents but relaunches no programs. Cannot restore *some* programs: option is additive to built-in default list already containing nvim, vim, htop, and nothing subtracts from it. Old snapshots need no external cleanup: resurrect's `remove_old_backups()` runs every save, honouring `@resurrect-delete-backup-after` and always keeping 5 newest.
- **claude-code** (`claude-code/.claude/`): global Claude Code config: `CLAUDE.md` (English learning feedback instructions), custom skills (`skills/`), `statusline-command.sh`. Stow places it at `~/.claude/`. Stow links this module **file by file**, not as dir: `~/.claude/` already holds untracked runtime state (`plugins/`, `projects/`, `ide/`, `settings.local.json`), so that state stays out of repo on its own; no `.gitignore` entry does that work.
  - **`settings.json` deliberately not tracked here.** It was, until both keys Claude Code writes into it turned out to leak work detail into a public repo: `extraKnownMarketplaces` holds internal git URLs, and `enabledPlugins` names each plugin by its marketplace, so a work marketplace shows up by name. That second one is easy to miss, value looks like a harmless boolean. Repo history rewritten to drop the file, see [History rewrites](#history-rewrites).
  - File now machine-local as a **real file** at `~/.claude/settings.json`, not a symlink into this module. Encrypted copy in `~/.private` (`claude-settings.json.age`), the private repo, so it survives a machine rebuild. `~/.private/private unlock` decrypts straight to its live path; do that before re-registering marketplaces with `claude plugin marketplace add <url>`; registration itself stays machine-local in `~/.claude/plugins/known_marketplaces.json`.
  - Anything genuinely portable (model, statusline, tui) can go in a tracked `settings.local.json`-style file later if it earns one. Not worth a second file today.
