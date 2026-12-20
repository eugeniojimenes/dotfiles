//@ pragma Env QT_QUICK_BACKEND=software
//@ pragma UseQApplication
import Quickshell
import "bar"

// The bar alone, with hot reload (Quickshell's default), while it is written: a frozen draft takes down only this
// process, never the notification daemon of shell.qml. Software backend, as shell.qml, so it looks the same there.
// Start: quickshell -p ~/.config/sway/panels/bar-dev.qml
ShellRoot {
  Bar {}
}
