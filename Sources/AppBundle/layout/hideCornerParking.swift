extension MonitorInfo {
    /// The rect whose bottom corner hidden windows are parked at. macOS keeps a strip of every window on screen.
    /// With cover-hide-corner, windows are parked at the edge of the screen and HideCornerOccluder covers that strip.
    /// Otherwise they are parked inside the visible rect, which excludes the Dock and the menu bar.
    @MainActor var hideCornerParkingRect: Rect { config.coverHideCorner ? rect : visibleRect }
}

extension MonitorInfo {
    /// With cover-hide-corner, a corner on the side of the Dock scores worse. macOS keeps part of every window inside the
    /// visible rect, so a window parked behind a visible Dock stays on screen next to it, wider than the cover.
    @MainActor func hideCornerDockPenalty(_ corner: OptimalHideCorner) -> Int {
        if !config.coverHideCorner { return 0 }
        return switch corner {
            case .bottomLeftCorner: visibleRect.minX > rect.minX ? 1 : 0
            case .bottomRightCorner: visibleRect.maxX < rect.maxX ? 1 : 0
        }
    }
}
