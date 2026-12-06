import Common

// With rerun-window-rules-on-reload, every config reload runs the on-window-detected rules again for the windows that
// are already open, oldest first, as `run-callback on-window-detected --for-every-window` would. Open windows keep
// their workspace: the rules run without their move-node-to-workspace and move-node-to-monitor commands, so only the
// other effects, such as `layout floating`, apply. The focus is put back afterwards, in case a rule moved it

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
            _ = await callback.run.withoutMoves.run(CmdEnv.defaultEnv.withWindowId(window.windowId), CmdIoImpl.emptyStdinIgnoringOut)
            if !callback.checkFurtherCallbacks { break }
        }
    }
    if let window = focus.windowOrNil, window.isBound, window.focusWindow() { return }
    _ = setFocus(to: focus.workspace.toLiveFocus())
}

extension Shell where T == any Command {
    /// The same commands without the ones that move a window to another workspace. They succeed without doing anything,
    /// so the commands chained after them with && still run
    fileprivate var withoutMoves: Self {
        switch self {
            case .empty: .empty
            case .cmd(let command): command is MoveNodeToWorkspaceCommand || command is MoveNodeToMonitorCommand ? .empty : self
            case .and(let it): .and(it.map(\.withoutMoves))
            case .or(let it): .or(it.map(\.withoutMoves))
            case .pipe(let it): .pipe(it.map(\.withoutMoves))
            case .seq(let it): .seq(it.map(\.withoutMoves))
        }
    }
}
