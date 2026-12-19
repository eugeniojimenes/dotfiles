//@ pragma Env QT_QUICK_BACKEND=software
// Always running, so software rendering: GL loads Mesa, LLVM and NVIDIA EGL at start, ~15 MB private more per process.
// Draws no shader effect (MultiEffect, ShaderEffect): static step `qs-backend`. Why: docs/sway.md.
import Quickshell
import "notifications"

// The always-on Quickshell process, started by ./shell/run (sway autostart): one process for what never closes, so
// its base memory is paid once. Each part lives in its own directory.
ShellRoot {
  Notifications {}
}
