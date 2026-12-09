import Common

// The closed windows cache stores the windows of hidden apps and the native fullscreen windows without their layout,
// and restoring the cache makes them floating. Normalization then records floating as their layout before they were
// hidden, so a tiling window comes back floating once its app is unhidden or it leaves fullscreen.
// With keep-hidden-window-layout, the cache keeps their container and their layout before they were hidden, and the
// restore puts them back as they were

struct FrozenUnconventionalWindowState: Sendable {
    let container: WindowParentCases.Kind
    let prevParentKind: WindowParentCases.Kind
}

@MainActor
func frozenUnconventionalWindowStates(_ workspace: Workspace) -> [OpaqueWindowId: FrozenUnconventionalWindowState] {
    var result: [OpaqueWindowId: FrozenUnconventionalWindowState] = [:]
    let containers: [(NonLeafTreeNodeObject, WindowParentCases.Kind)] = [
        (workspace.macOsNativeHiddenAppsWindowsContainer, .macosHiddenAppsWindowsContainer),
        (workspace.macOsNativeFullscreenWindowsContainer, .macosFullscreenWindowsContainer),
    ]
    for (container, kind) in containers {
        for case let window as Window in container.children {
            guard case .macos(let prevParentKind) = window.layoutReason else { continue }
            result[window.windowId] = FrozenUnconventionalWindowState(container: kind, prevParentKind: prevParentKind)
        }
    }
    return result
}

@MainActor
func restoreUnconventionalWindow(_ window: Window, _ state: FrozenUnconventionalWindowState?, workspace: Workspace) {
    guard config.keepHiddenWindowLayout, let state else {
        window.bindAsFloatingWindow(to: workspace)
        return
    }
    let container: NonLeafTreeNodeObject = switch state.container {
        case .macosFullscreenWindowsContainer: workspace.macOsNativeFullscreenWindowsContainer
        default: workspace.macOsNativeHiddenAppsWindowsContainer
    }
    window.layoutReason = .macos(prevParentKind: state.prevParentKind)
    window.bind(to: container, adaptiveWeight: WEIGHT_DOESNT_MATTER, index: INDEX_BIND_LAST)
}
