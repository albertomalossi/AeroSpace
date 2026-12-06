import Common

// Some apps animate a new window into place and finish the animation at their own frame, after AeroSpace has laid the
// window out, without reporting AXMoved or AXResized. Finder does it for a folder opened from the desktop: the window
// zooms out of the icon. The window then keeps the app's frame until something else triggers a refresh session.
// With relayout-after-window-opens, one more refresh session runs once such an animation is over

private let relayoutDelay: Duration = .milliseconds(500)

@MainActor private var relayoutTask: Task<(), any Error>? = nil

@MainActor
func scheduleRelayoutAfterWindowOpens() {
    if !config.relayoutAfterWindowOpens || isStartup || isUnitTest { return }
    relayoutTask?.cancel()
    relayoutTask = Task.startUnstructured { @MainActor in
        try await Task.sleep(for: relayoutDelay)
        if !TrayMenuModel.shared.isEnabled { return }
        scheduleCancellableCompleteRefreshSession(.ax("relayoutAfterWindowOpens"))
    }
}
