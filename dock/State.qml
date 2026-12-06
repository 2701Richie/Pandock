pragma Singleton
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import ".." as Shell

Singleton {
  id: root

  property bool loaded: false
  property bool enabled: true
  property bool autoHide: false
  property bool hideFullscreen: true
  property bool reserveSpace: true
  property bool allScreens: true
  property bool showPinned: true
  property bool showRunning: true
  property bool showOtherWorkspaces: true
  property bool magnification: true
  property string position: "bottom"
  property int iconSize: 44
  property int spacing: 8
  property real opacity: 0.86
  property var pinnedApps: [
    "firefox.desktop",
    "org.gnome.Nautilus.desktop",
    "kitty.desktop",
    "steam.desktop",
    "epic-games-launcher.desktop"
  ]

  readonly property var runningWindows: Object.values(Shell.NiriMsg._windows || {})

  function configObject() {
    return {
      enabled: enabled, autoHide: autoHide, hideFullscreen: hideFullscreen,
      reserveSpace: reserveSpace, allScreens: allScreens,
      showPinned: showPinned, showRunning: showRunning,
      showOtherWorkspaces: showOtherWorkspaces, magnification: magnification,
      position: position, iconSize: iconSize, spacing: spacing,
      opacity: opacity, pinnedApps: pinnedApps
    };
  }

  function save() {
    file.setText(JSON.stringify(configObject(), null, 2) + "\n");
  }

  function setValue(key, value) {
    if (!(key in configObject())) return;
    if (key === "iconSize") value = Math.max(32, Math.min(60, Math.round(value)));
    if (key === "spacing") value = Math.max(4, Math.min(16, Math.round(value)));
    if (key === "opacity") value = Math.max(0.45, Math.min(1, Number(value)));
    if (key === "position" && !["top", "bottom"].includes(value)) return;
    root[key] = value;
    save();
  }

  function canonicalId(id) {
    return String(id || "").replace(/\.desktop$/i, "").toLowerCase();
  }

  function isPinned(id) {
    const wanted = canonicalId(id);
    return pinnedApps.some(value => canonicalId(value) === wanted);
  }

  function findEntry(id) {
    const raw = String(id || "");
    const canonical = raw.replace(/\.desktop$/i, "");
    return DesktopEntries.byId(raw)
        || DesktopEntries.byId(canonical)
        || DesktopEntries.heuristicLookup(canonical)
        || DesktopEntries.applications.values.find(entry =>
          canonicalId(entry.id) === canonicalId(raw));
  }

  function iconFor(entry, appId) {
    if (entry && entry.icon)
      return Quickshell.iconPath(entry.icon, "application-x-executable");
    if (appId) {
      const info = Shell.NiriMsg._appInfo(appId);
      if (info && info.iconSource) return info.iconSource;
    }
    return Quickshell.iconPath("application-x-executable");
  }

  function windowsFor(entry, appId) {
    return runningWindows.filter(window => {
      if (!window.appId) return false;
      if (entry) return Shell.NiriMsg.appMatches(window.appId, entry.name, entry.id);
      return String(window.appId).toLowerCase() === String(appId || "").toLowerCase();
    });
  }

  function visibleWorkspaceIds(outputName) {
    if (showOtherWorkspaces) return null;
    return Shell.NiriMsg.workspaces
        .filter(workspace => workspace.output === outputName && (workspace.isFocused || workspace.isActive))
        .map(workspace => workspace.id);
  }

  function buildItems(outputName) {
    const result = [];
    const used = [];
    const workspaceIds = visibleWorkspaceIds(outputName);
    const allowed = window => workspaceIds === null || workspaceIds.includes(window.workspaceId);

    if (showPinned) {
      for (const id of pinnedApps) {
        const entry = findEntry(id);
        if (!entry || entry.noDisplay || !entry.command || entry.command.length === 0) continue;
        const matches = windowsFor(entry, id).filter(allowed);
        result.push({
          id: entry.id, name: entry.name, iconSource: iconFor(entry, ""),
          pinned: true, running: matches.length > 0,
          focused: matches.some(window => window.isFocused),
          windowIds: matches.map(window => window.id)
        });
        used.push(entry.id);
      }
    }

    if (showRunning) {
      const groups = [];
      for (const window of runningWindows) {
        if (!allowed(window) || !window.appId) continue;
        const entry = DesktopEntries.heuristicLookup(window.appId)
            || DesktopEntries.byId(window.appId)
            || DesktopEntries.heuristicLookup(String(window.appId).toLowerCase());
        const id = entry ? entry.id : "wm:" + window.appId;
        // Only suppress a running item when it truly belongs to an app already pinned.
        // Compare against each pinned entry, not the window's own resolved entry.
        const alreadyPinned = used.some(value => {
          if (canonicalId(value) === canonicalId(id)) return true;
          const pinnedEntry = findEntry(value);
          return !!pinnedEntry && Shell.NiriMsg.appMatches(
              window.appId, pinnedEntry.name, pinnedEntry.id);
        });
        if (alreadyPinned) continue;
        let group = groups.find(item => item.id === id);
        if (!group) {
          group = { id: id, name: entry ? entry.name : window.appId,
            iconSource: iconFor(entry, window.appId), entry: entry, windows: [] };
          groups.push(group);
        }
        group.windows.push(window);
      }
      if (result.some(item => item.pinned) && groups.length > 0)
        result.push({ id: "__dock_separator__", separator: true });
      for (const group of groups) {
        result.push({
          id: group.id, name: group.name, iconSource: group.iconSource,
          pinned: false, running: true,
          focused: group.windows.some(window => window.isFocused),
          windowIds: group.windows.map(window => window.id)
        });
        used.push(group.id);
      }
    }
    return result;
  }

  readonly property var items: buildItems(Shell.NiriMsg.focusedOutputName)
  function itemsForOutput(outputName) { return buildItems(outputName); }

  function availableApps(query) {
    const wanted = String(query || "").trim().toLowerCase();
    return DesktopEntries.applications.values.filter(entry => {
      if (entry.noDisplay || entry.runInTerminal || !entry.command || entry.command.length === 0)
        return false;
      if (isPinned(entry.id)) return false;
      if (!wanted) return false;
      return entry.name.toLowerCase().includes(wanted)
          || entry.id.toLowerCase().includes(wanted)
          || String(entry.genericName || "").toLowerCase().includes(wanted);
    }).slice(0, 8).map(entry => ({
      id: entry.id, name: entry.name, iconSource: iconFor(entry, "")
    }));
  }

  function appName(id) { return findEntry(id)?.name || id; }
  function appIcon(id) { return iconFor(findEntry(id), ""); }

  function addApp(id) {
    const entry = findEntry(id);
    if (!entry || entry.noDisplay || isPinned(entry.id)) return;
    pinnedApps = pinnedApps.concat([entry.id]);
    save();
  }

  function removeApp(id) {
    const wanted = canonicalId(id);
    pinnedApps = pinnedApps.filter(value => canonicalId(value) !== wanted);
    save();
  }

  function movePin(id, direction) {
    const index = pinnedApps.indexOf(id);
    const target = index + direction;
    if (index < 0 || target < 0 || target >= pinnedApps.length) return;
    const next = pinnedApps.slice();
    const value = next[index];
    next[index] = next[target];
    next[target] = value;
    pinnedApps = next;
    save();
  }

  function activate(id) {
    const entry = findEntry(id);
    const windows = windowsFor(entry, id);
    if (windows.length) {
      const focusedIndex = windows.findIndex(window => window.isFocused);
      const target = windows.length > 1
          ? windows[(focusedIndex + 1) % windows.length]
          : windows[0];
      Shell.NiriMsg.focusWindow(target.id);
      return;
    }
    if (entry) entry.execute();
  }

  FileView {
    id: file
    path: StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/pond-dock/dock.json"
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        const saved = JSON.parse(text());
        const boolKeys = ["enabled", "autoHide", "hideFullscreen", "reserveSpace", "allScreens",
          "showPinned", "showRunning", "showOtherWorkspaces", "magnification"];
        for (const key of boolKeys)
          if (typeof saved[key] === "boolean") root[key] = saved[key];
        if (["top", "bottom"].includes(saved.position)) root.position = saved.position;
        if (Number.isFinite(saved.iconSize)) root.iconSize = Math.max(32, Math.min(60, Math.round(saved.iconSize)));
        if (Number.isFinite(saved.spacing)) root.spacing = Math.max(4, Math.min(16, Math.round(saved.spacing)));
        if (Number.isFinite(saved.opacity)) root.opacity = Math.max(0.45, Math.min(1, saved.opacity));
        if (Array.isArray(saved.pinnedApps)) root.pinnedApps = saved.pinnedApps.filter(id => typeof id === "string");
      } catch (e) { console.warn("Dock settings:", e); }
      root.loaded = true;
    }
    onLoadFailed: error => {
      if (error !== FileViewError.FileNotFound) {
        console.warn("Dock settings could not be read:", error);
        return;
      }
      root.loaded = true;
      Qt.callLater(root.save);
    }
  }
}