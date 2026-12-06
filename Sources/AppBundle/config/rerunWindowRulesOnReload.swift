import Common

// With rerun-window-rules-on-reload, every config reload runs the on-window-detected rules again for the windows that
// are already open, oldest first, as `run-callback on-window-detected --for-every-window` would. Rules that move a
// window with --focus-follows-window would take the focus along, so the focus is put back afterwards

@MainActor
func rerunWindowRulesAfterReload() async {
    if !config.rerunWindowRulesOnReload || isStartup { return }
    await rerunWindowRules(for: MacWindow.allWindows.sorted { $0.windowId.rawId < $1.windowId.rawId })
}

@MainActor
func rerunWindowRules(for windows: [Window]) async {
    let focus = globalFocus
    for window in windows {
        switch window.windowParentCases {
            case .tilingContainer, .floatingWindowsContainer, .macosMinimizedWindowsContainer,
                 .macosFullscreenWindowsContainer, .macosHiddenAppsWindowsContainer:
                break
            case .macosPopupWindowsContainer, nil:
                continue
        }
        for callback in config.onWindowDetected where await callback.matches(window) {
            _ = await callback.run.run(CmdEnv.defaultEnv.withWindowId(window.windowId), CmdIoImpl.emptyStdinIgnoringOut)
            if !callback.checkFurtherCallbacks { break }
        }
    }
    if let window = focus.windowOrNil, window.isBound, window.focusWindow() { return }
    _ = setFocus(to: focus.workspace.toLiveFocus())
}
