//@ pragma Env QT_QUICK_BACKEND=software
// Always running, so software rendering: GL loads Mesa, LLVM and NVIDIA EGL at start, ~15 MB private more per process.
// Draws no shader effect (MultiEffect, ShaderEffect): static step `qs-backend`. Why: docs/sway.md.
import QtQuick
import Quickshell
import Quickshell.Io
import "notifications"

// The always-on Quickshell process, started by ./shell/run (sway autostart): one process for what never closes, so
// its base memory is paid once. Each part lives in its own directory. Spec: docs/specs/shell-reload.md.
ShellRoot {
  // WARN: no reload on file change: a saved draft stuck in a JavaScript loop would freeze the notification popups with
  // it. Edits go live through ./shell/reload, which checks the edited tree in a headless Sway first.
  settings.watchFiles: false

  Notifications {}

  IpcHandler {
    target: "shell"

    // Liveness probe of shell/reload and rescue: a frozen event loop never answers.
    function ping(): string { return "ok" }
    // Later: the reply goes out before the reload tears this handler down.
    function reload(): void { Qt.callLater(() => Quickshell.reload(false)) }
  }
}
