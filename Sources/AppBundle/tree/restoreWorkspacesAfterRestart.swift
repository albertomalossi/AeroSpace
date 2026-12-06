import AppKit
import Common

// With restore-workspaces-after-restart, AeroSpace writes down the workspace of every window and the focused workspace
// whenever they change. When it starts again, the windows found at startup go back to their workspaces and the focused
// workspace is focused again. A window is known by its app's pid and its macOS window id, which stay the same for as
// long as the app runs. The file is in the temporary directory, because the window ids don't survive a reboot

private let stateUrl = FileManager.default.temporaryDirectory.appending(component: "aerospace-workspaces-after-restart.json")

private struct SavedWorkspaces: Codable, Equatable {
    var focusedWorkspace: String
    var windows: [String: String] // "<pid>:<macOS window id>" to workspace name
}

/// The state that the previous AeroSpace process left behind. Read once, before the first save overwrites it
@MainActor private let savedByPreviousProcess: SavedWorkspaces? =
    (try? Data(contentsOf: stateUrl)).flatMap { try? JSONDecoder().decode(SavedWorkspaces.self, from: $0) }

/// The windows that haven't been registered yet. A window can be found after the startup scan, when a refresh session
/// that runs during startup, e.g. for a CLI command, registers it first. Registered windows are dropped on save, so a
/// window that AeroSpace loses track of and finds again later isn't sent back to an old workspace
@MainActor private var windowsToRestore: [String: String] = savedByPreviousProcess?.windows ?? [:]

@MainActor private var lastSaved: SavedWorkspaces? = nil

@MainActor
private func restartKey(_ windowId: OpaqueWindowId, _ macApp: MacApp) -> String? {
    macApp.nativeWindowId(of: windowId).map { "\(macApp.pid):\($0)" }
}

/// The workspace a window had before AeroSpace restarted. Windows opened since then have new macOS window ids, so they
/// are never in the saved state
@MainActor
func workspaceBeforeRestart(_ windowId: OpaqueWindowId, _ macApp: MacApp) -> Workspace? {
    guard config.restoreWorkspacesAfterRestart, !isUnitTest,
          let key = restartKey(windowId, macApp),
          let name = windowsToRestore[key]
    else { return nil }
    return Workspace.get(byName: name)
}

@MainActor
func restoreFocusedWorkspaceAfterRestart() {
    guard config.restoreWorkspacesAfterRestart, !isUnitTest, let name = savedByPreviousProcess?.focusedWorkspace else { return }
    _ = Workspace.get(byName: name).focusWorkspace()
}

@MainActor
func saveWorkspacesForRestart() {
    if !config.restoreWorkspacesAfterRestart || isUnitTest { return }
    _ = windowsToRestore // Read the previous state before it's overwritten below
    var windows: [String: String] = [:]
    for window in MacWindow.allWindows {
        guard let key = restartKey(window.windowId, window.macApp) else { continue }
        windowsToRestore.removeValue(forKey: key)
        if let workspace = window.nodeWorkspace { windows[key] = workspace.name }
    }
    let state = SavedWorkspaces(focusedWorkspace: globalFocus.workspace.name, windows: windows)
    if state == lastSaved { return }
    lastSaved = state
    try? JSONEncoder().encode(state).write(to: stateUrl, options: .atomic)
}
