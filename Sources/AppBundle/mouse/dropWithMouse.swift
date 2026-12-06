import AppKit
import Common

// With enable-longer-side-split, a tiling window dragged with the mouse changes the tree once, when it's dropped,
// instead of swapping places with every window it passes over.

/// The tiling window that is being dragged with the mouse
@MainActor var draggedTilingWindowId: OpaqueWindowId? = nil
/// Dragging the left or top border of a window also moves it. Such a drag is a resize, and it never ends with a drop
@MainActor var isMouseManipulationResize: Bool = false

/// The part of a tile, measured from each side, where a drop splits the tile. A drop in the center swaps the windows
private let dropSplitZone: CGFloat = 0.3

@MainActor
func dropDraggedTilingWindowIfNeeded() {
    defer {
        draggedTilingWindowId = nil
        isMouseManipulationResize = false
    }
    guard config.enableLongerSideSplit, !isMouseManipulationResize,
          let windowId = draggedTilingWindowId, let window = Window.get(byId: windowId), window.parent is TilingContainer
    else { return }
    let mouseLocation = mouseLocation
    let targetWorkspace = mouseLocation.monitorApproximation.visibleWorkspace
    let target = mouseLocation
        .findWindowRecursively(in: targetWorkspace.rootTilingContainer, virtual: false, fullscreenCoversAll: false)?
        .takeIf { $0 != window }
    if let target {
        dropTilingWindow(window, onto: target, at: mouseLocation)
    } else if targetWorkspace != window.nodeWorkspace { // Dropped onto an empty space of another monitor
        window.unbindFromParent()
        let binding = targetWorkspace.prepareLongerSideSplit()
        window.bind(to: binding.parent, adaptiveWeight: binding.adaptiveWeight, index: binding.index)
    }
}

/// A drop near a side of the target splits the target, and the dropped window takes the half on that side.
/// A drop in the center, or onto a window of an accordion container, swaps the two windows.
@MainActor
func dropTilingWindow(_ window: Window, onto target: Window, at point: Point) {
    guard window != target, let rect = target.lastAppliedLayoutPhysicalRect ?? target.computedLayoutRect,
          rect.width > 0 && rect.height > 0
    else { return }
    let x = (point.x - rect.minX) / rect.width
    let y = (point.y - rect.minY) / rect.height
    let sides: [(distance: CGFloat, orientation: Orientation, insertBefore: Bool)] = [
        (x, .h, true), (1 - x, .h, false), (y, .v, true), (1 - y, .v, false),
    ]
    guard let side = sides.min(by: { $0.distance < $1.distance }), side.distance < dropSplitZone,
          (target.parent as? TilingContainer)?.layout == .tiles
    else {
        swapWindows(mruDominant: window, target)
        return
    }
    window.unbindFromParent() // The window and the target might be siblings
    guard let binding = target.prepareSplit(side.orientation, insertBefore: side.insertBefore) else { return }
    window.bind(to: binding.parent, adaptiveWeight: binding.adaptiveWeight, index: binding.index)
}
