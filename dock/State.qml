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
  property int revealDelay: 80
  property int hideDelay: 450
  property bool showLabels: true
  property bool showWindowCount: true
  property string hoverEffect: "lift"
  property string motion: "full"
  property int cornerRadius: 18
  property string backgroundStyle: "theme"
  property var appGroups: []
  property var presets: []
  property string openedGroup: ""
  property string openedGroupScreen: ""
  property string visibilityOverride: "auto"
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
      opacity: opacity, pinnedApps: pinnedApps,
      revealDelay: revealDelay, hideDelay: hideDelay,
      showLabels: showLabels, showWindowCount: showWindowCount,
      hoverEffect: hoverEffect, motion: motion, cornerRadius: cornerRadius,
      backgroundStyle: backgroundStyle, appGroups: appGroups, presets: presets
    };
  }

  function save() {
    file.setText(JSON.stringify(configObject(), null, 2) + "\n");
  }

  function setValue(key, value) {
    const boolKeys = ["enabled", "autoHide", "hideFullscreen", "reserveSpace", "allScreens",
      "showPinned", "showRunning", "showOtherWorkspaces", "magnification", "showLabels", "showWindowCount"];
    const numberKeys = ["iconSize", "spacing", "opacity", "revealDelay", "hideDelay", "cornerRadius"];
    const allowed = boolKeys.concat(numberKeys, ["position", "hoverEffect", "motion", "backgroundStyle"]);
    if (!allowed.includes(key)) return;
    if (boolKeys.includes(key) && typeof value !== "boolean") return;
    if (numberKeys.includes(key) && !Number.isFinite(Number(value))) return;
    if (key === "iconSize") value = Math.max(32, Math.min(60, Math.round(value)));
    if (key === "spacing") value = Math.max(4, Math.min(16, Math.round(value)));
    if (key === "opacity") value = Math.max(0.45, Math.min(1, Number(value)));
    if (key === "revealDelay") value = Math.max(0, Math.min(800, Math.round(value)));
    if (key === "hideDelay") value = Math.max(100, Math.min(2000, Math.round(value)));
    if (key === "cornerRadius") value = Math.max(8, Math.min(32, Math.round(value)));
    if (key === "hoverEffect" && !["none", "lift", "zoom", "glow"].includes(value)) return;
    if (key === "motion" && !["full", "reduced", "off"].includes(value)) return;
    if (key === "backgroundStyle" && !["theme", "solid"].includes(value)) return;
    if (key === "position" && !["top", "bottom"].includes(value)) return;
    root[key] = value;
    save();
  }

  function canonicalId(id) {
    return String(id || "").replace(/^wm:/i, "").replace(/\.desktop$/i, "").toLowerCase();
  }

  function isPinned(id) {
    const wanted = canonicalId(id);
    return pinnedApps.some(value => canonicalId(value) === wanted);
  }

  function findEntry(id) {
    const raw = String(id || "").replace(/^wm:/i, "");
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
      const wanted = String(appId || "").replace(/^wm:/i, "").toLowerCase();
      return String(window.appId).toLowerCase() === wanted;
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
      for (const group of appGroups) {
        const apps = (group.apps || []).filter(id => !!findEntry(id));
        if (apps.length === 0) continue;
        const first = findEntry(apps[0]);
        const matches = runningWindows.filter(window => apps.some(id => {
          const entry = findEntry(id);
          return entry && Shell.NiriMsg.appMatches(window.appId, entry.name, entry.id);
        }) && allowed(window));
        result.push({
          id: "group:" + group.id, group: true, groupId: group.id,
          name: group.name || "App group", iconSource: iconFor(first, ""),
          pinned: true, running: matches.length > 0,
          focused: matches.some(window => window.isFocused),
          windowIds: matches.map(window => window.id), appCount: apps.length
        });
        for (const id of apps) used.push(id);
      }
    }

    if (showRunning) {
      const groups = [];
      for (const window of runningWindows) {
        if (!allowed(window) || !window.appId) continue;
        const grouped = appGroups.some(group => (group.apps || []).some(id => {
          const entry = findEntry(id);
          return entry && Shell.NiriMsg.appMatches(window.appId, entry.name, entry.id);
        }));
        if (showPinned && grouped) continue;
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

  function isGrouped(id) {
    const wanted = canonicalId(id);
    return appGroups.some(group => (group.apps || []).some(value => canonicalId(value) === wanted));
  }

  function addGroup(name, appIds) {
    const cleanName = String(name || "").trim().slice(0, 32);
    const apps = [...new Set((appIds || []).filter(id => findEntry(id)).map(id => findEntry(id).id))];
    if (!cleanName || apps.length < 2) return false;
    const id = "group-" + Date.now().toString(36);
    appGroups = appGroups.concat([{ id: id, name: cleanName, apps: apps }]);
    pinnedApps = pinnedApps.filter(value => !apps.some(id => canonicalId(id) === canonicalId(value)));
    save();
    return true;
  }

  function removeGroup(id) {
    const group = groupById(id);
    if (group) pinnedApps = pinnedApps.concat(group.apps.filter(value => !isPinned(value)));
    appGroups = appGroups.filter(group => group.id !== id);
    if (openedGroup === id) { openedGroup = ""; openedGroupScreen = ""; }
    save();
  }

  function renameGroup(id, name) {
    const cleanName = String(name || "").trim().slice(0, 32);
    if (!cleanName) return;
    appGroups = appGroups.map(group => group.id === id ? Object.assign({}, group, { name: cleanName }) : group);
    save();
  }

  function addToGroup(groupId, appId) {
    const entry = findEntry(appId);
    if (!entry) return;
    appGroups = appGroups.map(group => group.id === groupId && !group.apps.some(id => canonicalId(id) === canonicalId(entry.id))
      ? Object.assign({}, group, { apps: group.apps.concat([entry.id]) }) : group);
    pinnedApps = pinnedApps.filter(id => canonicalId(id) !== canonicalId(entry.id));
    save();
  }

  function removeFromGroup(groupId, appId) {
    appGroups = appGroups.map(group => group.id === groupId
      ? Object.assign({}, group, { apps: group.apps.filter(id => canonicalId(id) !== canonicalId(appId)) }) : group);
    save();
  }

  function groupById(id) { return appGroups.find(group => group.id === id) || null; }

  function appearanceObject() {
    return {
      position: position, iconSize: iconSize, spacing: spacing, opacity: opacity,
      cornerRadius: cornerRadius, backgroundStyle: backgroundStyle,
      hoverEffect: hoverEffect, motion: motion, magnification: magnification,
      showLabels: showLabels, showWindowCount: showWindowCount
    };
  }

  function applyAppearance(saved) {
    if (!saved || typeof saved !== "object" || Array.isArray(saved)) return false;
    const boolKeys = ["magnification", "showLabels", "showWindowCount"];
    const numberKeys = ["iconSize", "spacing", "opacity", "cornerRadius"];
    const allowed = ["position", "iconSize", "spacing", "opacity", "cornerRadius",
      "backgroundStyle", "hoverEffect", "motion", "magnification", "showLabels", "showWindowCount"];
    for (const key of allowed) {
      if (!(key in saved)) continue;
      if (boolKeys.includes(key) && typeof saved[key] !== "boolean") continue;
      if (numberKeys.includes(key) && !Number.isFinite(Number(saved[key]))) continue;
      if (key === "position" && !["top", "bottom"].includes(saved[key])) continue;
      if (key === "backgroundStyle" && !["theme", "solid"].includes(saved[key])) continue;
      if (key === "hoverEffect" && !["none", "lift", "zoom", "glow"].includes(saved[key])) continue;
      if (key === "motion" && !["full", "reduced", "off"].includes(saved[key])) continue;
      setValue(key, saved[key]);
    }
    save();
    return true;
  }

  function exportAppearance(path) {
    if (!path) return false;
    appearanceExport.path = path;
    appearanceExport.setText(JSON.stringify(appearanceObject(), null, 2) + "\n");
    return true;
  }

  function importAppearance(path) {
    if (!path) return false;
    appearanceImport.path = path;
    appearanceImport.reload();
    return true;
  }

  function savePreset(name) {
    const cleanName = String(name || "").trim().slice(0, 32);
    if (!cleanName) return false;
    const snapshot = {
      position: position, iconSize: iconSize, spacing: spacing, opacity: opacity,
      cornerRadius: cornerRadius, backgroundStyle: backgroundStyle,
      hoverEffect: hoverEffect, motion: motion, magnification: magnification,
      showLabels: showLabels, showWindowCount: showWindowCount
    };
    const preset = { name: cleanName, settings: snapshot };
    presets = presets.filter(item => item.name.toLowerCase() !== cleanName.toLowerCase()).concat([preset]);
    save();
    return true;
  }

  function loadPreset(name) {
    const preset = presets.find(item => item.name === name);
    if (!preset || !preset.settings) return false;
    return applyAppearance(preset.settings);
  }

  function deletePreset(name) {
    presets = presets.filter(item => item.name !== name);
    save();
  }

  function availableApps(query) {
    const wanted = String(query || "").trim().toLowerCase();
    return DesktopEntries.applications.values.filter(entry => {
      if (entry.noDisplay || entry.runInTerminal || !entry.command || entry.command.length === 0)
        return false;
      if (isPinned(entry.id) || isGrouped(entry.id)) return false;
      if (!wanted) return false;
      return entry.name.toLowerCase().includes(wanted)
          || entry.id.toLowerCase().includes(wanted)
          || String(entry.genericName || "").toLowerCase().includes(wanted);
    }).slice(0, 8).map(entry => ({
      id: entry.id, name: entry.name, iconSource: iconFor(entry, "")
    }));
  }

  function appName(id) { return findEntry(id)?.name || String(id || "").replace(/^wm:/i, ""); }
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

  function closeWindows(id) {
    const entry = findEntry(id);
    const windows = windowsFor(entry, id);
    for (const window of windows)
      Quickshell.execDetached(["niri", "msg", "action", "close-window", "--id", String(window.id)]);
  }

  function movePinTo(id, targetIndex) {
    const index = pinnedApps.indexOf(id);
    const target = Math.max(0, Math.min(pinnedApps.length - 1, Math.round(targetIndex)));
    if (index < 0 || index === target) return;
    const next = pinnedApps.slice();
    next.splice(index, 1);
    next.splice(target, 0, id);
    pinnedApps = next;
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

  function activate(id, outputName) {
    if (String(id).startsWith("group:")) {
      openedGroup = String(id).slice(6);
      openedGroupScreen = String(outputName || Shell.NiriMsg.focusedOutputName);
      return;
    }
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

  function resetDefaults() {
    enabled = true; autoHide = false; hideFullscreen = true; reserveSpace = true;
    allScreens = true; showPinned = true; showRunning = true; showOtherWorkspaces = true;
    magnification = true; position = "bottom"; iconSize = 44; spacing = 8;
    opacity = 0.86; revealDelay = 80; hideDelay = 450; showLabels = true;
    showWindowCount = true; hoverEffect = "lift"; motion = "full";
    cornerRadius = 18; backgroundStyle = "theme"; visibilityOverride = "auto";
    save();
  }

  function cycleWindows(id, direction) {
    const entry = findEntry(id);
    const windows = windowsFor(entry, id);
    if (!windows.length) return;
    const focusedIndex = windows.findIndex(window => window.isFocused);
    const start = focusedIndex < 0 ? 0 : focusedIndex;
    const target = windows[(start + (direction < 0 ? windows.length - 1 : 1)) % windows.length];
    Shell.NiriMsg.focusWindow(target.id);
  }

  FileView {
    id: appearanceExport
    path: ""
    printErrors: false
  }

  FileView {
    id: appearanceImport
    path: ""
    printErrors: false
    onLoaded: {
      try { root.applyAppearance(JSON.parse(text())); }
      catch (e) { console.warn("Appearance import failed:", e); }
    }
    onLoadFailed: error => console.warn("Appearance import could not be read:", error)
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
        if (Number.isFinite(saved.revealDelay)) root.revealDelay = Math.max(0, Math.min(800, saved.revealDelay));
        if (Number.isFinite(saved.hideDelay)) root.hideDelay = Math.max(100, Math.min(2000, saved.hideDelay));
        if (typeof saved.showLabels === "boolean") root.showLabels = saved.showLabels;
        if (typeof saved.showWindowCount === "boolean") root.showWindowCount = saved.showWindowCount;
        if (["none", "lift", "zoom", "glow"].includes(saved.hoverEffect)) root.hoverEffect = saved.hoverEffect;
        if (["full", "reduced", "off"].includes(saved.motion)) root.motion = saved.motion;
        if (Number.isFinite(saved.cornerRadius)) root.cornerRadius = Math.max(8, Math.min(32, saved.cornerRadius));
        if (["theme", "solid"].includes(saved.backgroundStyle)) root.backgroundStyle = saved.backgroundStyle;
        if (Array.isArray(saved.appGroups)) root.appGroups = saved.appGroups.filter(group =>
          group && typeof group.id === "string" && typeof group.name === "string" && Array.isArray(group.apps));
        if (Array.isArray(saved.presets)) root.presets = saved.presets.filter(preset =>
          preset && typeof preset.name === "string" && preset.settings && typeof preset.settings === "object");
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
