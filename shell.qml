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
  IpcHandler {
    target: "dock-control"
    function show(): void { Dock.State.visibilityOverride = "show"; }
    function hide(): void { Dock.State.visibilityOverride = "hide"; }
    function toggle(): void {
      if (Dock.State.visibilityOverride === "show") Dock.State.visibilityOverride = "hide";
      else if (Dock.State.visibilityOverride === "hide") Dock.State.visibilityOverride = "show";
      else Dock.State.visibilityOverride = Dock.State.autoHide ? "show" : "hide";
    }
    function status(): string {
      return JSON.stringify({ enabled: Dock.State.enabled, autoHide: Dock.State.autoHide,
        position: Dock.State.position, screens: Quickshell.screens.length,
        runningWindows: Dock.State.runningWindows.length,
        groups: Dock.State.appGroups.length, dockItems: Dock.State.items.length,
        iconSize: Dock.State.iconSize, visibility: Dock.State.visibilityOverride });
    }
    function groups(): string { return JSON.stringify(Dock.State.appGroups); }
    function createGroup(name: string, appsList: string): bool {
      const apps = String(appsList || "").split(";").map(id => id.trim()).filter(Boolean);
      return Dock.State.addGroup(name, apps);
    }
    function removeGroup(id: string): void { Dock.State.removeGroup(id); }
    function renameGroup(id: string, name: string): void { Dock.State.renameGroup(id, name); }
    function movePin(id: string, index: int): void { Dock.State.movePinTo(id, index); }
    function pins(): string { return JSON.stringify(Dock.State.pinnedApps); }
    function setValue(key: string, value: string): void {
      const boolKeys = ["enabled", "autoHide", "hideFullscreen", "reserveSpace", "allScreens",
        "showPinned", "showRunning", "showOtherWorkspaces", "magnification", "showLabels", "showWindowCount"];
      const numberKeys = ["iconSize", "spacing", "opacity", "revealDelay", "hideDelay", "cornerRadius"];
      let parsed = value;
      if (boolKeys.includes(key)) parsed = value === "true";
      else if (numberKeys.includes(key)) parsed = Number(value);
      Dock.State.setValue(key, parsed);
    }
    function savePreset(name: string): bool { return Dock.State.savePreset(name); }
    function loadPreset(name: string): bool { return Dock.State.loadPreset(name); }
    function exportAppearance(path: string): bool { return Dock.State.exportAppearance(path); }
    function importAppearance(path: string): bool { return Dock.State.importAppearance(path); }
  }
}
