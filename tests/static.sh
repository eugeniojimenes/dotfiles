#!/usr/bin/env bash
# Static layer: lint, format, config parse, packaging, leak scan. Every step runs, exit 1 if any failed.
# Run from the repo root through `bin/check static`: the flake source holds only tracked files, a working tree also
# holds ignored ones that would trip gitleaks.

set -uo pipefail
export LC_ALL=C.UTF-8 # grep -P needs it for \x{2014}, qmllint warns without it

failed=()
# Panel Text with a bound value, or a component root Text whose users set it, declares its textFormat. The default
# AutoText turns a string holding a tag into rich text, and rich text fetches <img src> over the network: a
# notification title, window title, track name or SSID could make the machine call out. Literal text needs nothing.
plain_text() {
  local hits
  hits=$(find sway/.config/sway/panels -name '*.qml' -print0 | xargs -0 awk '
    function code(s) { gsub(/"([^"\\]|\\.)*"/, "\"\"", s); sub(/\/\/.*/, "", s); return s }
    FNR == 1 { depth = 0; open = 0 }
    {
      c = code($0)
      if (!open && match(c, /(^|[^A-Za-z0-9_.])Text[ \t]*\{/)) {
        rest = substr(c, RSTART + RLENGTH)
        if (gsub(/\}/, "}", rest) > gsub(/\{/, "{", rest)) {
          # One-line block: Text { text: "x"; color: ... }
          fmt = $0 ~ /textFormat[ \t]*:/
          lit = $0 ~ /[{;][ \t]*text[ \t]*:[ \t]*"[^"]*"[ \t]*[;}]/
          if (!fmt && !lit) print FILENAME ":" FNR
          next
        }
        open = 1; start = FNR; base = depth; fmt = 0; lit = 0
      } else if (open && depth == base + 1) {
        if ($0 ~ /^[ \t]*textFormat[ \t]*:/) fmt = 1
        if ($0 ~ /^[ \t]*text[ \t]*:/) lit = $0 ~ /^[ \t]*text[ \t]*:[ \t]*"[^"]*"[ \t]*(\/\/.*)?$/
      }
      depth += gsub(/\{/, "{", c) - gsub(/\}/, "}", c)
      if (open && depth <= base) {
        if (!fmt && !lit) print FILENAME ":" start
        open = 0
      }
    }')
  [[ -z $hits ]] && return 0
  echo "Text without textFormat (bound text = textFormat: Text.PlainText, or StyledText for vetted markup):"
  echo "$hits"
  return 1
}

# tmux.conf loads in an isolated server with the pinned tmux: a command or option a new tmux dropped fails here, and
# bin/update runs bin/check right after moving nixpkgs. Plugin run-shell lines skipped (/etc/tmux absent in the sandbox).
tmux_config() {
  local dir rc=0 out
  dir=$(mktemp -d)
  grep -v '^run-shell ' tmux/.config/tmux/tmux.conf >"$dir/tmux.conf"
  out=$(TMUX_TMPDIR=$dir tmux -S "$dir/s" -f /dev/null new-session -d 'sleep 60' \; source-file "$dir/tmux.conf" 2>&1) ||
    rc=1
  [[ -z $out ]] || { echo "$out" && rc=1; }
  tmux -S "$dir/s" kill-server 2>/dev/null
  rm -rf "$dir"
  return "$rc"
}

# Rule and skill frontmatter is valid YAML with its keys: a loader that cannot parse it skips the skill (OpenCode,
# Codex) or loads the rule without its paths (Claude Code).
frontmatter() {
  local f rc=0 fm
  for f in harness/rules/*.md harness/skills/*/SKILL.md; do
    fm=$(awk 'NR == 1 && /^---$/ { on = 1; next } on && /^---$/ { exit } on' "$f")
    if [[ -z $fm ]] || ! yq -e . <<<"$fm" >/dev/null 2>&1; then
      echo "$f: frontmatter missing or not valid YAML" && rc=1
      continue
    fi
    case $f in
      harness/rules/*) yq -e '.description and .paths and .globs' <<<"$fm" >/dev/null 2>&1 ;;
      *) yq -e '.name and .description' <<<"$fm" >/dev/null 2>&1 ;;
    esac || { echo "$f: frontmatter lacks a required key" && rc=1; }
  done
  return "$rc"
}

# Every rule and skill is wired to every tool: Cursor link, "Area rules" line in AGENTS.md (Codex and OpenCode find rules
# only there), row in both READMEs. `paths` (Claude Code) and `globs` (Cursor) hold the same patterns. A miss is silent:
# the tool runs without the rule.
harness_wiring() {
  local f name readme rc=0
  [[ .claude/rules -ef harness/rules ]] || { echo ".claude/rules does not link to harness/rules" && rc=1; }
  for f in .claude/skills .agents/skills; do
    [[ $f -ef harness/skills ]] || { echo "$f does not link to harness/skills" && rc=1; }
  done
  for f in harness/rules/*.md; do
    name=$(basename "$f" .md)
    [[ .cursor/rules/$name.mdc -ef $f ]] || { echo "$f: no link .cursor/rules/$name.mdc" && rc=1; }
    grep -q "^- .* = \`$f\`$" AGENTS.md || { echo "$f: not in AGENTS.md \"Area rules\"" && rc=1; }
    yq --front-matter=extract -e '(.paths | join(", ")) == .globs' "$f" >/dev/null 2>&1 ||
      { echo "$f: paths and globs differ" && rc=1; }
  done
  for f in .cursor/rules/*; do
    [[ -e $f ]] || { echo "$f: dangling link" && rc=1; }
  done
  for f in harness/skills/*/SKILL.md; do
    name=$(basename "$(dirname "$f")")
    [[ $(yq --front-matter=extract .name "$f") == "$name" ]] || { echo "$f: name is not its directory's" && rc=1; }
  done
  # Both ways: a row for a removed rule or skill shows up too.
  for readme in harness/README.md harness/README.pt-br.md; do
    diff <(printf '%s\n' harness/rules/*.md harness/skills/*/ | sed 's|^harness/skills/||; s|^harness/||; s|/$||' | sort) \
      <(grep -oP '^\| `\K(rules/)?[a-z-]+(\.md)?(?=` \|)' "$readme" | sort) >"$tmp/rows" ||
      { echo "$readme: rows (>) differ from the files (<)" && grep '^[<>]' "$tmp/rows" && rc=1; }
  done
  return "$rc"
}

# NixOS has no /bin/bash. services.envfs fakes it for outside scripts, so a wrong shebang here would go unnoticed.
shebang() {
  local hits
  hits=$(find . -path ./.git -prune -o -type f -exec awk '
    FNR == 1 { if (/^#![ \t]*(\/usr)?\/bin\/bash/) print FILENAME; nextfile }' {} +)
  [[ -z $hits ]] && return 0
  echo "bash scripts start with #!/usr/bin/env bash:"
  echo "$hits"
  return 1
}

# The files bin/keybindings reads, same rule as its parser: title on the line right above. Workspace bindcodes get theirs
# generated there.
binding_titles() {
  local hits
  hits=$(awk '
    FNR == 1 { titled = 0 }
    /^[ \t]*bind(sym|code)[ \t]/ && !titled && !/^[ \t]*bindcode .*[ \t]workspace number / { print FILENAME ":" FNR ": " $0 }
    { titled = /^[ \t]*#: ./ }' sway/.config/sway/config sway/.config/sway/config.d/*)
  [[ -z $hits ]] && return 0
  echo "binding without a \`#: <title>\` line right above it:"
  echo "$hits"
  return 1
}

# Connector names shift with driver load order: outputs go by "<make> <model> <serial>".
output_names() {
  ! grep -nE '^[^#]*\boutput[[:space:]]+"?(eDP|DP|HDMI|DVI|VGA|LVDS)-' sway/.config/sway/config \
    sway/.config/sway/config.d/* sway/.config/sway/hosts/*
}

# A panel imports its own .mjs files and those of common/, never another panel's: logic two panels use moves to common/.
panel_imports() {
  local p=sway/.config/sway/panels file line target owner from rc=0
  while IFS=: read -r file line target; do
    owner=${file#"$p"/}
    if [[ $owner == */* ]]; then
      owner=${owner%%/*} from=${target#../}
      [[ $target != */* ]] && continue # file beside it
    else
      owner=${owner%.qml} from=$target
    fi
    [[ ${from%%/*} == common || ${from%%/*} == "$owner" ]] || { echo "$file:$line: imports $target" && rc=1; }
  done < <(grep -rnoP '^\s*(import|export|\})[^"]*"\K[^"]+\.mjs(?=")' "$p")
  return "$rc"
}

step() {
  printf '\n== %s\n' "$1"
  "${@:2}" || failed+=("$1")
}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Found by shebang, not extension: most scripts have none, the panel toggles are #!/bin/sh.
shell_files() {
  find . -path ./.git -prune -o -type f -exec awk '
    FNR == 1 { if (/^#!.*[\/ ](sh|bash|dash|bats)[ \t]*$/) print FILENAME; nextfile }' {} +
}

# warning and up: style notes (quoting a known-single word, A && B || C after a printf) are noise here.
# SC2088: `~` inside quotes is display text in these scripts, never a path to expand.
shellcheck_all() { shell_files | xargs -d '\n' shellcheck -S warning -e SC2088; }

# Lint only: the format step already runs nixfmt (treefmt.nix). hardware.nix = nixos-generate-config output, verbatim.
statix_check() { statix check -i 'nixos/hosts/*/hardware.nix' .; }

# Once per host file, `hostname` faked so `include hosts/$(hostname)` loads it. Headless backend: no seat here. A set
# DBUS_SESSION_BUS_ADDRESS stops the nixpkgs wrapper from starting dbus-run-session, which has no config in a sandbox.
sway_config() {
  local host out status rc=0
  mkdir -p "$tmp/bin" "$tmp/run"
  chmod 700 "$tmp/run"
  for host in sway/.config/sway/hosts/*; do
    printf '#!%s\necho %s\n' "$BASH" "${host##*/}" >"$tmp/bin/hostname"
    chmod +x "$tmp/bin/hostname"
    out=$(PATH=$tmp/bin:$PATH XDG_RUNTIME_DIR=$tmp/run WLR_BACKENDS=headless WLR_RENDERER=pixman \
      DBUS_SESSION_BUS_ADDRESS=disabled: sway -C -c sway/.config/sway/config 2>&1)
    status=$?
    # HACK: -C exits 0 on errors inside an included file: the log decides too. Full log only on a crash, it is mostly
    # fontconfig noise.
    if ((status)); then
      printf '%s\nhost %s: sway -C exit %d\n' "$out" "${host##*/}" "$status"
      rc=1
    elif grep -F '[ERROR]' <<<"$out"; then
      echo "host ${host##*/}"
      rc=1
    fi
  done
  return $rc
}

# Types resolve against Qt and Quickshell, so a misspelt type, property or import fails. Off: unqualified and comma
# (style), uncreatable-type and signal-handler-parameters (Quickshell's type info misses PanelWindow's constructor and
# I3IpcEvent; both work at runtime).
qml_lint() {
  local qt qs
  qt=$(dirname "$(readlink -f "$(command -v qmllint)")")/../lib/qt-6/qml
  # HACK: Qt 6.12 qmltyperegistrar writes a one-line opaque stub into each Quickshell module for a type it borrows from
  # another (UntypedObjectModel, QuickshellScreenInfo), and qmllint takes the stub: `.values`, `screen.name` and
  # `margins.top` read as missing. Lint against a copy without the stubs, so the real types resolve.
  qs=$tmp/qs-qml
  cp -rL "$(dirname "$(readlink -f "$(command -v quickshell)")")/../lib/qt-6/qml" "$qs"
  chmod -R u+w "$qs"
  find "$qs" -name '*.qmltypes' -exec sed -i '/isTypeOpaque: true; name: "[A-Za-z]*"; accessSemantics: "value" }/d' {} +
  # Absolute paths: given relative ones, qmllint 6.12 misses the qmldir beside the file (singleton Theme).
  find "$PWD/sway/.config/sway" -name '*.qml' -print0 | xargs -0 qmllint -I "$qt" -I "$qs" -W 0 \
    --unqualified disable --comma disable --uncreatable-type disable --signal-handler-parameters disable
}

# Every entry file in panels/ (lock included, in its dry mode) loaded for real by Quickshell in a headless Sway (pixman,
# no GPU, no seat). qmllint follows plain QML import rules; Quickshell does not (it refuses imports outside the entry
# file's dir), so only a real load proves the panel starts. Pass = "Configuration Loaded" in its log; D-Bus and PipeWire
# errors on the way are expected here.
# Headless Sway (pixman, no GPU, no seat) for the panel steps. Sets `run`, `sock` (IPC) and `sp` (its PID); clients
# go through `in_sway`.
sway_up() {
  local _
  run=$(mktemp -d "$tmp/run.XXXX") sock='' # own dir per Sway: a dead one's wayland-1 would push the next to wayland-2
  printf 'output HEADLESS-1 resolution 1920x1080\n' >"$tmp/sway.cfg"
  env -i PATH="$PATH" HOME="$tmp/home" XDG_RUNTIME_DIR="$run" WLR_BACKENDS=headless WLR_RENDERER=pixman \
    WLR_LIBINPUT_NO_DEVICES=1 DBUS_SESSION_BUS_ADDRESS=disabled: sway -c "$tmp/sway.cfg" >"$tmp/sway.log" 2>&1 &
  sp=$!
  for _ in $(seq 100); do
    for sock in "$run"/sway-ipc.*; do [[ -S $sock ]] && return 0; done
    sock=''
    sleep 0.1
  done
  cat "$tmp/sway.log"
  kill "$sp"
  return 1
}
in_sway() {
  env -i PATH="$PATH" HOME="$tmp/home" XDG_RUNTIME_DIR="$run" WAYLAND_DISPLAY=wayland-1 SWAYSOCK="$sock" \
    QT_QPA_PLATFORM=wayland "$@"
}

panels_load() {
  local run sock sp qml q rc=0 _
  sway_up || return 1
  for qml in sway/.config/sway/panels/*.qml; do
    in_sway SWAY_LOCK_DRY=1 quickshell -p "$PWD/$qml" >"$tmp/qs.log" 2>&1 &
    q=$!
    for _ in $(seq 100); do
      grep -q 'Configuration Loaded' "$tmp/qs.log" && break
      kill -0 "$q" 2>/dev/null || break
      sleep 0.1
    done
    kill "$q" 2>/dev/null
    wait "$q" 2>/dev/null
    if grep -q 'Configuration Loaded' "$tmp/qs.log"; then
      echo "ok   $qml"
    else
      echo "FAIL $qml"
      grep -E 'ERROR|caused' "$tmp/qs.log"
      rc=1
    fi
  done
  kill "$sp"
  wait "$sp" 2>/dev/null
  return $rc
}

# The lock screen locks for real in headless Sway and a copy of its file unlocks itself (PAM needs a password the
# sandbox has not got): the process must exit, else the `lock` script sees "already locked" and never locks again,
# and the screen must not turn red (exit before the unlock reached Sway).
lock_unlock() {
  local run sock sp dir=$tmp/unlock-panels q pixel _
  sway_up || return 1
  cp -r sway/.config/sway/panels "$dir" && chmod -R u+w "$dir"
  sed -i 's|^  PamContext {|  Timer { interval: 500; running: lock.secure; onTriggered: lock.locked = false }\n\n&|' "$dir/lock.qml"
  in_sway QT_QUICK_BACKEND=software SWAY_LOCK_MARKER="$tmp/unlocked" quickshell -p "$dir/lock.qml" >"$tmp/unlock.log" 2>&1 &
  q=$!
  for _ in $(seq 100); do
    kill -0 "$q" 2>/dev/null || break
    sleep 0.1
  done
  # Red = Sway saw the client go while still locked: the exit came before the unlock reached it.
  pixel=$(in_sway grim -o HEADLESS-1 -t ppm - | tail -c 3 | od -An -tu1 | tr -s ' ')
  if kill -0 "$q" 2>/dev/null || [[ ! -e $tmp/unlocked || $pixel == ' 255 0 0' ]]; then
    echo "locked: $([[ -e $tmp/unlocked ]] && echo yes || echo no), still running 10 s later: $(kill -0 "$q" 2>/dev/null && echo yes || echo no), pixel:$pixel"
    grep -E 'ERROR|error [0-9]+:|Protocol error' "$tmp/unlock.log"
    kill "$q" "$sp" 2>/dev/null
    wait "$q" "$sp" 2>/dev/null
    return 1
  fi
  kill "$sp" 2>/dev/null
  wait "$sp" 2>/dev/null
}

# The lock screen locks for real in headless Sway, a copy of its file is edited, and the session must stay locked.
# Quickshell reloads a config when its files change (default): a reload recreates the lock surfaces on outputs that
# have them, Sway kills the client for it and paints the abandoned lock red. Pass = Quickshell alive and the output not
# red (the last pixel of a grim capture).
lock_reload() {
  local run sock sp dir=$tmp/lock-panels q pixel alive=0 _
  sway_up || return 1
  cp -r sway/.config/sway/panels "$dir" && chmod -R u+w "$dir"
  # Software scene graph: the sandbox has no GL driver, and a lock surface renders (the dry load in panels-load does not).
  in_sway QT_QUICK_BACKEND=software SWAY_LOCK_MARKER="$tmp/locked" quickshell -p "$dir/lock.qml" >"$tmp/lock.log" 2>&1 &
  q=$!
  for _ in $(seq 100); do
    [[ -e $tmp/locked ]] && break
    sleep 0.1
  done
  echo '// edited while locked' >>"$dir/lock.qml"
  sleep 4
  kill -0 "$q" 2>/dev/null && alive=1
  pixel=$(in_sway grim -o HEADLESS-1 -t ppm - | tail -c 3 | od -An -tu1 | tr -s ' ')
  kill "$q" "$sp" 2>/dev/null
  wait "$q" "$sp" 2>/dev/null
  if [[ ! -e $tmp/locked ]] || ((! alive)) || [[ $pixel == ' 255 0 0' ]]; then
    echo "locked: $([[ -e $tmp/locked ]] && echo yes || echo no), alive after the edit: $alive, pixel:$pixel"
    grep -E 'ERROR|error [0-9]+:|Protocol error' "$tmp/lock.log"
    return 1
  fi
}

# Seat keyboard after the active one goes away (fcitx5 destroys its virtual keyboard on every focus change). Sway 1.12
# left the seat with none: a client binding wl_keyboard then got enter and modifiers with no keymap, and Chromium-based
# apps crashed at start (docs/bugs/chromium-keymap-crash.md). Same order with wtype: keyboard A stays, B types (so it
# is the active one) and exits, then a new client must get a keymap. Fails on a Sway without the fix (sway #9328):
# dropping the sway overlay in nixos/common.nix is safe once this passes without it.
seat_keyboard() {
  local run sock sp a q _ ready=''
  sway_up || return 1
  printf 'import Quickshell\nShellRoot { FloatingWindow {} }\n' >"$tmp/keyboard.qml"
  in_sway wtype -k shift_l -s 30000 &
  a=$!
  # A in the seat with its keymap before B types: A late would make it the active one and pass on a broken Sway.
  for _ in $(seq 100); do
    in_sway swaymsg -t get_inputs | jq -e 'any(.[]; .type == "keyboard" and (.xkb_layout_names | length) > 0)' \
      >/dev/null && ready=1 && break
    sleep 0.1
  done
  if [[ -z $ready ]]; then
    echo "keyboard A never joined the seat with a keymap"
    kill "$a" "$sp" 2>/dev/null
    return 1
  fi
  in_sway wtype x
  in_sway WAYLAND_DEBUG=1 QT_QUICK_BACKEND=software quickshell -p "$tmp/keyboard.qml" >"$tmp/keyboard.log" 2>&1 &
  q=$!
  for _ in $(seq 100); do
    grep -qE 'wl_keyboard#[0-9]+\.modifiers\(' "$tmp/keyboard.log" && break
    sleep 0.1
  done
  kill "$q" "$a" "$sp" 2>/dev/null
  wait "$q" "$a" "$sp" 2>/dev/null
  grep -oE 'wl_keyboard#[0-9]+\.(keymap|enter|modifiers)\([^)]*\)' "$tmp/keyboard.log"
  if ! grep -qE 'wl_keyboard#[0-9]+\.keymap\(1,' "$tmp/keyboard.log"; then
    echo "new client got no xkb keymap after the active keyboard went away"
    return 1
  fi
}

json() { jq empty docs/media.json; }

# claude-code/.claude/ = prompt text, em-dash used as a list separator the model reads (see docs/claude-code.md).
em_dash() {
  local hits
  hits=$(grep -rnIP --exclude-dir=.git '\x{2014}' .)
  (($? < 2)) || return 1 # 1 = no match, 2 = grep broke
  hits=$(grep -v '^\./claude-code/\.claude/' <<<"$hits")
  [[ -z $hits ]] || {
    echo "$hits"
    return 1
  }
}

# Human docs come in pairs, <x>.md + <x>.pt-br.md (docs/specs/ excluded: English only), root README-pt-br.md the odd
# name out. A missing pair only warns (a new page lands in one language first). One paragraph = one line in both, so
# a pair holds the same count of non-empty lines: a mismatch fails (heading, paragraph, bullet or row on one side only).
# A sentence edited inside a line is out of reach here: the pre-commit hook warns when one side is staged alone.
doc_pairs() {
  local f pt n_en n_pt rc=0
  for f in README.md docs/*.md harness/*.md; do
    case $f in
      *.pt-br.md)
        [[ -f ${f%.pt-br.md}.md ]] || echo "warning: $f has no English pair"
        continue
        ;;
      README.md) pt=README-pt-br.md ;;
      *) pt=${f%.md}.pt-br.md ;;
    esac
    [[ -f $pt ]] || { echo "warning: $f has no pt-br pair" && continue; }
    n_en=$(grep -cv '^[[:space:]]*$' "$f") n_pt=$(grep -cv '^[[:space:]]*$' "$pt")
    ((n_en == n_pt)) || { echo "$f has $n_en non-empty lines, $pt has $n_pt" && rc=1; }
  done
  return "$rc"
}

# Every `Test:` reference in docs/specs points at something that exists: a bats file holding that exact @test name, or
# a step of this file. A renamed @test would otherwise leave its criterion pointing at nothing.
spec_tests() {
  local ref file name cited rc=0
  cited=$(grep -ohP '`tests/unit/[^`]+\.bats: "[^"]+"`' docs/specs/*.md | tr -d '`' | sort -u)
  while IFS= read -r ref; do
    file=${ref%%: *} name=${ref#*: \"} name=${name%\"}
    # sed: a name holding `$` is written `\$` in the bats source. grep reads to the end (no -q): quitting at the first
    # match can break sed's pipe, sed then fails and pipefail reports "missing" (flaky).
    [[ -f $file ]] && sed 's/\\\$/$/g' "$file" | grep -F "@test \"$name\"" >/dev/null || { echo "missing: $ref" && rc=1; }
  done <<<"$cited"
  # Reverse: a bats file some spec cites = every test in it cited, so a new test gets its criterion. Files no spec
  # cites yet (script not specced) skipped.
  while IFS= read -r file; do
    while IFS= read -r name; do
      grep -qxF "$file: \"$name\"" <<<"$cited" || { echo "uncited: $file: \"$name\"" && rc=1; }
    done < <(sed -n 's/\\\$/$/g; s/^@test "\(.*\)" {.*$/\1/p' "$file")
  done < <(cut -d: -f1 <<<"$cited" | sort -u)
  while IFS= read -r ref; do
    grep -qx "step ${ref#*: } .*" "${BASH_SOURCE[0]}" || { echo "missing: $ref" && rc=1; }
  done < <(grep -ohP '`tests/static\.sh: [a-z-]+`' docs/specs/*.md | tr -d '`')
  # QtTest: each test function runs only through its `qt <fn>;` line in the bats file beside it.
  while IFS= read -r file; do
    while IFS= read -r name; do
      grep -qF "qt $name;" "${file%.qml}.bats" 2>/dev/null || { echo "no bats wrapper: $file: $name" && rc=1; }
    done < <(grep -oP 'function \Ktest_\w+' "$file")
  done < <(grep -rlF 'import QtTest' tests/unit --include='*.qml')
  return "$rc"
}

# Wiring a manual pass per panel would only re-check: every Sway path the bar, the Sway config, the panels (the menu's
# tree in panels/menu/menu.mjs included) and the NixOS config (session start, screen-share portal hooks) run exists; each panel toggle names only its own entry file; a toggle that starts a panel starts a PanelShell one and
# closes it by its exact command line.
sway_paths() {
  local s=sway/.config/sway p f name rc=0
  while IFS= read -r p; do
    [[ -e $s/$p ]] || { echo "missing: $p" && rc=1; }
  done < <(grep -ohP '(\.config/sway|\$dir)/\K[a-z][^ "'"'"';)`$]*' "$s"/config "$s"/config.d/* \
    "$s"/panels/*.qml "$s"/panels/*/*.qml "$s"/panels/*/*.mjs nixos/*.nix nixos/hosts/*/*.nix |
    sort -u)
  for f in "$s"/panels/*/toggle; do
    name=${f%/toggle} name=${name##*/}
    # shell = the always-on process: a panel living in it (notifications) is reached there over IPC.
    grep -oP 'panels/\K[a-z-]+(?=\.qml)' "$f" | grep -vqxE "$name|shell" && { echo "$f: names another panel" && rc=1; }
    grep -q 'exec quickshell -p' "$f" || continue
    grep -q 'PanelShell {' "$s/panels/$name.qml" || { echo "$s/panels/$name.qml: no PanelShell" && rc=1; }
    # Close by exact command line: a loose pkill -f pattern kills any process whose command line holds it.
    grep -q 'pkill -fx "quickshell -p $qml"' "$f" || { echo "$f: close with pkill -fx \"quickshell -p \$qml\"" && rc=1; }
  done
  return "$rc"
}

# Catppuccin Mocha only: every hex colour the desktop's own files use is one of its 26 (alpha aside), so a typo or a
# colour pasted from elsewhere fails here. QML writes #AARRGGBB, the others RRGGBB[AA]. The alacritty theme is the
# upstream file, left out; 00000000 = fully transparent.
palette() {
  local s=sway/.config/sway rc=0 file line hex
  local mocha='f5e0dc f2cdcd f5c2e7 cba6f7 f38ba8 eba0ac fab387 f9e2af a6e3a1 94e2d5 89dceb 74c7ec 89b4fa b4befe cdd6f4
    bac2de a6adc8 9399b2 7f849c 6c7086 585b70 45475a 313244 1e1e2e 181825 11111b'
  while IFS=: read -r file line hex; do
    hex=${hex,,}
    [[ $hex == 00000000 ]] && continue
    if [[ $file == *.qml ]]; then hex=${hex: -6}; else hex=${hex:0:6}; fi
    [[ " ${mocha//$'\n'/ } " == *" $hex "* ]] || { echo "$file:$line: #$hex is not a Catppuccin Mocha colour" && rc=1; }
  done < <(
    grep -rnoP '"#\K(?:[0-9a-fA-F]{2})?[0-9a-fA-F]{6}(?=")' --include='*.qml' "$s/panels"
    grep -noP '#\K[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?\b' "$s"/config.d/* "$s/bin/float"
    grep -noP '=\K[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?$' "$s/apps/fuzzel.ini" "$s/apps/swaylock"
  )
  return "$rc"
}

# Always-on panels (a <name>/run supervisor starts them) render in software to save RAM (docs/sway.md). The software
# backend draws no shader effect, so one in such a panel's files, or in a directory it imports, would silently vanish.
qs_backend() {
  local p=sway/.config/sway/panels rc=0 run qml dirs dir files
  for run in "$p"/*/run; do
    qml=${run%/run}.qml
    grep -qx '//@ pragma Env QT_QUICK_BACKEND=software' "$qml" || { echo "$qml: always on, no software backend pragma" && rc=1; }
    mapfile -t dirs < <(grep -oP '^import "\K[^"./]+(?="$)' "$qml")
    shopt -s nullglob
    files=("$qml" "${run%/run}"/*.qml)
    for dir in "${dirs[@]}"; do files+=("$p/$dir"/*.qml); done
    shopt -u nullglob
    if grep -nE '\b(MultiEffect|ShaderEffect) *\{' "${files[@]}"; then
      echo "shader effect above: the software backend of $qml does not draw it"
      rc=1
    fi
  done
  return "$rc"
}

# The gate of panels/shell/reload, run for real both ways: this tree passes, and a copy whose shell.qml freezes in a Timer
# 2 s after loading fails. bash: no /usr/bin/env in the build sandbox.
shell_alive() {
  local p=sway/.config/sway/panels dir=$tmp/frozen-panels out
  bash "$p/shell/reload" --check || return 1
  cp -r "$p" "$dir" && chmod -R u+w "$dir" || return 1
  sed -i 's/^ShellRoot {$/ShellRoot {\n  Timer { interval: 2000; running: true; onTriggered: { while (true) {} } }/' "$dir/shell.qml"
  grep -q 'while (true)' "$dir/shell.qml" || { echo "frozen copy not made: shell.qml changed shape" && return 1; }
  # The loop branch itself: a copy that fails some other way (did not load) proves nothing.
  if out=$(bash "$dir/shell/reload" --check 2>&1); then
    echo "a shell.qml stuck in a JavaScript loop passed the check"
    return 1
  fi
  grep -q 'stopped answering' <<<"$out" || {
    echo "frozen copy failed, but not for the loop: $out"
    return 1
  }
}

# `nix fmt` would change nothing: treefmt (treefmt.nix) on a writable copy, the diff shown when it would.
format_check() {
  local src=$tmp/fmt d
  cp -r . "$src" && chmod -R u+w "$src" || return 1
  (cd "$src" && treefmt --no-cache --quiet) || return 1
  d=$(diff -ru --no-dereference . "$src") && return 0
  head -80 <<<"$d"
  echo "fix: nix fmt"
  return 1
}

# Packaging only (two modules shipping one file, a bad name): live-home state is dotfiles-doctor's job.
stow_dry() {
  local d mods=()
  mkdir -p "$tmp/home"
  for d in */; do
    d=${d%/}
    [[ -n $(find "$d" -mindepth 1 -maxdepth 1 -name '.*' -print -quit) ]] && mods+=("$d")
  done
  echo "modules: ${mods[*]}"
  stow -n -d . -t "$tmp/home" "${mods[@]}"
}

leaks() { gitleaks dir --no-banner --redact -v .; }

step shellcheck shellcheck_all
step shebang shebang
step statix statix_check
step format format_check
step sway-config sway_config
step tmux-config tmux_config
step qmllint qml_lint
step panels-load panels_load
step lock-reload lock_reload
step lock-unlock lock_unlock
step seat-keyboard seat_keyboard
step qs-backend qs_backend
step shell-alive shell_alive
step json json
step sway-paths sway_paths
step binding-titles binding_titles
step output-names output_names
step panel-imports panel_imports
step palette palette
step plain-text plain_text
step em-dash em_dash
step doc-pairs doc_pairs
step spec-tests spec_tests
step frontmatter frontmatter
step harness-wiring harness_wiring
step stow stow_dry
step gitleaks leaks

if ((${#failed[@]})); then
  printf '\nFAILED: %s\n' "${failed[*]}"
  exit 1
fi
printf '\nstatic: all passed\n'
