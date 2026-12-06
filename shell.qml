import QtQuick
import Quickshell
import Quickshell.Io
import "dock" as Dock
import "settings" as Settings

ShellRoot {
  Variants {
    model: Quickshell.screens
    delegate: Scope {
      required property var modelData
      Dock.Window { screen: modelData }
    }
  }
  Settings.Window {}
  IpcHandler {
    target: "dock-settings"
    function open(): void { Settings.State.open(); }
    function close(): void { Settings.State.close(); }
    function toggle(): void { Settings.State.opened ? Settings.State.close() : Settings.State.open(); }
  }
}