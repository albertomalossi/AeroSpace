import AppKit
import Common

extension Workspace {
    /// With enable-longer-side-split, a tiling window that enters the workspace takes half of an existing tile
    /// instead of becoming one more sibling of the most recent window.
    ///
    /// The tile is wrapped into a new container with two children, the tile and the room for the new window. The
    /// container is split along the longer side of the tile and inherits its weight, so the other tiles keep their
    /// size. When either window closes, normalization flattens the container and the remaining window gets the whole
    /// tile back. Splitting the same tile again nests another container, so repeated splits on one axis work the same.
    ///
    /// The window to bind must be unbound before calling this function.
    @MainActor
    func prepareLongerSideSplit(of target: Window? = nil) -> BindingData {
        let target = target ?? longerSideSplitTarget
        guard let target, let (parent, index) = target.nearestAliveTilingParent() else {
            return BindingData(parent: rootTilingContainer, adaptiveWeight: WEIGHT_AUTO, index: INDEX_BIND_LAST)
        }
        let orientation = parent.children[index].computedLayoutRect?.longerSide ?? parent.orientation.opposite
        return target.prepareSplit(orientation, insertBefore: false)
            ?? BindingData(parent: rootTilingContainer, adaptiveWeight: WEIGHT_AUTO, index: INDEX_BIND_LAST)
    }

    /// The focused tile. Otherwise the most recent tile: binding a window also makes it the most recent one, so the
    /// most recent window isn't necessarily the focused one. When the most recent window isn't a tile (e.g. a
    /// floating panel is focused, or the app is hidden), the most recent tile of the root tiling container
    @MainActor
    private var longerSideSplitTarget: Window? {
        if let focused = globalFocus.windowOrNil, focused.nodeWorkspace == self, focused.parent is TilingContainer {
            return focused
        }
        if let window = mostRecentWindowRecursive, window.parent is TilingContainer {
            return window
        }
        return rootTilingContainer.mostRecentFocusableWindowRecursive(where: { $0.lifeStatus.isInhabited })
    }
}

extension Window {
    /// Splits the tile of this window in two halves along `orientation`, and returns the binding of the other half.
    /// `insertBefore` puts the other half left of or above the tile. `nil` if the window isn't a tile.
    /// The window to bind must be unbound before calling this function. See Workspace.prepareLongerSideSplit
    @MainActor
    func prepareSplit(_ orientation: Orientation, insertBefore: Bool) -> BindingData? {
        guard let (parent, index) = nearestAliveTilingParent() else { return nil }
        let tile = parent.children[index]
        if parent.layout == .accordion {
            return BindingData(parent: parent, adaptiveWeight: WEIGHT_AUTO, index: insertBefore ? index : index + 1)
        }
        if parent.isRootContainer && parent.inhabitedChildren.count == 1 {
            // A container with a single tile has no visible orientation, so it's safe to change it
            parent.changeOrientation(orientation)
            return BindingData(parent: parent, adaptiveWeight: WEIGHT_AUTO, index: insertBefore ? index : index + 1)
        }
        let binding = tile.unbindFromParent()
        let container = TilingContainer(parent: parent, adaptiveWeight: binding.adaptiveWeight, orientation, .tiles, index: binding.index)
        tile.bind(to: container, adaptiveWeight: WEIGHT_AUTO, index: 0)
        return BindingData(parent: container, adaptiveWeight: WEIGHT_AUTO, index: insertBefore ? 0 : 1)
    }
}

extension TreeNode {
    /// The rect the node is laid out at, computed from the weights in the tree. Unlike lastAppliedLayoutPhysicalRect,
    /// it's up to date right after the tree changes, and available on workspaces that aren't visible.
    /// Gaps are ignored.
    @MainActor
    var computedLayoutRect: Rect? {
        guard let parent else { return nil }
        if let workspace = parent as? Workspace {
            return workspace.workspaceMonitorInfo.visibleRectPaddedByOuterGaps
        }
        guard let container = parent as? TilingContainer, let rect = container.computedLayoutRect else { return nil }
        if container.layout == .accordion { return rect }
        let orientation = container.orientation
        let siblings = container.inhabitedChildren
        let total = siblings.sumOfDouble { $0.getWeight(orientation) }
        guard total > 0 else { return rect }
        let before = siblings.prefix { $0 !== self }.sumOfDouble { $0.getWeight(orientation) }
        let length = rect.getDimension(orientation)
        let start = length * before / total
        let size = length * getWeight(orientation) / total
        return switch orientation {
            case .h: Rect(topLeftX: rect.topLeftX + start, topLeftY: rect.topLeftY, width: size, height: rect.height)
            case .v: Rect(topLeftX: rect.topLeftX, topLeftY: rect.topLeftY + start, width: rect.width, height: size)
        }
    }
}

extension Rect {
    var longerSide: Orientation { width >= height ? .h : .v }
}
