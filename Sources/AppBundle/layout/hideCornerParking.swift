extension MonitorInfo {
    /// The rect whose bottom corner hidden windows are parked at. macOS keeps a strip of every window on screen.
    /// With cover-hide-corner, windows are parked at the edge of the screen and HideCornerOccluder covers that strip.
    /// Otherwise they are parked inside the visible rect, which excludes the Dock and the menu bar.
    @MainActor var hideCornerParkingRect: Rect { config.coverHideCorner ? rect : visibleRect }
}
