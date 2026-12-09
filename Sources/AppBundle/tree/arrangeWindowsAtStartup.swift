import AppKit
import Common

// With enable-longer-side-split, the windows found at startup are placed as upstream places them, one more column each,
// because they are registered in no particular order and before any tile has a size. Once they are all registered, a
// workspace that holds only a row of windows is arranged again: the workspace is split in two along its longer side, each
// half is split along its own longer side, and so on, so four windows on a landscape monitor become four quadrants

@MainActor
func arrangeWindowsFoundAtStartup() {
    if !config.enableLongerSideSplit { return }
    for workspace in Workspace.all {
        arrangeByLongerSideSplits(workspace)
    }
}

@MainActor
func arrangeByLongerSideSplits(_ workspace: Workspace) {
    let root = workspace.rootTilingContainer
    let windows = root.children.compactMap { $0 as? Window }
    // Only a flat row of windows, as upstream's placement leaves it. Two windows are already split along the longer side
    guard root.layout == .tiles, windows.count > 2, windows.count == root.children.count else { return }
    let rect = workspace.workspaceMonitorInfo.visibleRectPaddedByOuterGaps
    for window in windows {
        window.unbindFromParent()
    }
    root.changeOrientation(rect.width >= rect.height ? .h : .v)
    fill(root, windows[...], width: rect.width, height: rect.height)
}

/// Binds the windows to the container, which is already split along the longer side of `width` x `height`
@MainActor
private func fill(_ container: TilingContainer, _ windows: ArraySlice<Window>, width: CGFloat, height: CGFloat) {
    let isHorizontal = container.orientation == .h
    let halfWidth = isHorizontal ? width / 2 : width
    let halfHeight = isHorizontal ? height : height / 2
    let middle = windows.startIndex + windows.count / 2
    for half in [windows[..<middle], windows[middle...]] {
        if half.count == 1 {
            half.first.orDie().bind(to: container, adaptiveWeight: 1, index: INDEX_BIND_LAST)
        } else {
            let child = TilingContainer(parent: container, adaptiveWeight: 1, halfWidth >= halfHeight ? .h : .v, .tiles, index: INDEX_BIND_LAST)
            fill(child, half, width: halfWidth, height: halfHeight)
        }
    }
}
