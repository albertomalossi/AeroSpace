import AppKit

extension TreeNode {
    /// The most recent window that can take the focus without side effects, skipping containers without windows.
    /// Windows of hidden macOS apps are skipped, because natively focusing one makes macOS unhide its app.
    func mostRecentFocusableWindowRecursive(where predicate: (Window) -> Bool = { _ in true }) -> Window? {
        if let window = self as? Window {
            return window.isWindowOfHiddenMacosApp || !predicate(window) ? nil : window
        }
        if self is MacosHiddenAppsWindowsContainer { return nil }
        for child in _mruChildren {
            if let window = child.mostRecentFocusableWindowRecursive(where: predicate) { return window }
        }
        return nil
    }
}

extension Window {
    /// The app can be hidden before normalizeLayoutReason moves the window to MacosHiddenAppsWindowsContainer
    var isWindowOfHiddenMacosApp: Bool {
        parent is MacosHiddenAppsWindowsContainer || (app as? MacApp)?.nsApp.isHidden == true
    }
}

extension Workspace {
    /// The focus to restore on this workspace after `deadWindow` closes. When another window of the workspace has
    /// the focus, it keeps it. A closed floating window, such as a tool panel, hands the focus to the most recent
    /// window of its own app, so that closing a panel returns to the document it belongs to.
    @MainActor
    func focusAfterWindowDestruction(of deadWindow: Window, wasFloating: Bool) -> LiveFocus {
        if let focused = globalFocus.windowOrNil, focused != deadWindow, focused.nodeWorkspace == self, !focused.isWindowOfHiddenMacosApp {
            return LiveFocus(windowOrNil: focused, workspace: self)
        }
        let app = deadWindow.app
        if wasFloating, let window = mostRecentFocusableWindowRecursive(where: { $0.app.pid == app.pid }) {
            return LiveFocus(windowOrNil: window, workspace: self)
        }
        return toLiveFocus()
    }
}
