import Common
import OrderedCollections

// With hide-extra-monitors-in-menu-bar, the menu bar leaves out the monitors that show a workspace that isn't listed in
// persistent-workspaces, such as the stub workspace that AeroSpace creates for a monitor that is connected only now and
// then. The focused workspace is always shown

@MainActor
func monitorsShownInMenuBar(_ monitors: [MonitorInfo]) -> [MonitorInfo] {
    if !config.hideExtraMonitorsInMenuBar { return monitors }
    let focusedWorkspaceName = globalFocus.workspace.name
    return monitors.filter {
        isShownInMenuBar($0.visibleWorkspace.name, focusedWorkspaceName: focusedWorkspaceName, persistentWorkspaces: config.persistentWorkspaces)
    }
}

func isShownInMenuBar(_ workspaceName: String, focusedWorkspaceName: String, persistentWorkspaces: OrderedSet<String>) -> Bool {
    workspaceName == focusedWorkspaceName || persistentWorkspaces.contains(workspaceName)
}
