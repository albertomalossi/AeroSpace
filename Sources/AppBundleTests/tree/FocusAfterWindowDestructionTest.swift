@testable import AppBundle
import Testing

@MainActor
@Suite(.serializedGlobally)
struct FocusAfterWindowDestructionTest {
    init() { setUpWorkspacesForTests() }

    @Test func testToLiveFocus_skipsWindowsOfHiddenApps() {
        let workspace = Workspace.get(byName: name)
        TestWindow.new(id: 1, parent: workspace.rootTilingContainer)
        TestWindow.new(id: 2, parent: workspace.macOsNativeHiddenAppsWindowsContainer) // Most recent

        assertEquals(workspace.toLiveFocus().windowOrNil?.windowId, 1)
    }

    @Test func testToLiveFocus_onlyWindowsOfHiddenApps() {
        let workspace = Workspace.get(byName: name)
        TestWindow.new(id: 1, parent: workspace.macOsNativeHiddenAppsWindowsContainer)

        assertNil(workspace.toLiveFocus().windowOrNil)
        assertEquals(workspace.toLiveFocus().workspace, workspace)
    }

    @Test func testClosedFloatingWindow_focusesTheMostRecentVisibleWindow() {
        let workspace = Workspace.get(byName: name)
        TestWindow.new(id: 1, parent: workspace.rootTilingContainer)
        TestWindow.new(id: 2, parent: workspace.macOsNativeHiddenAppsWindowsContainer)
        let panel = TestWindow.new(id: 3, parent: workspace.floatingWindowsContainer)

        assertTrue(panel.focusWindow())
        panel.unbindFromParent()
        let focus = workspace.focusAfterWindowDestruction(of: panel, wasFloating: true)
        assertEquals(focus.windowOrNil?.windowId, 1)
    }

    @Test func testClosedBackgroundWindow_keepsTheFocus() {
        let workspace = Workspace.get(byName: name)
        let focused = TestWindow.new(id: 1, parent: workspace.rootTilingContainer)
        assertTrue(focused.focusWindow())
        let background = TestWindow.new(id: 2, parent: workspace.rootTilingContainer) // Most recent, not focused

        background.unbindFromParent()
        let focus = workspace.focusAfterWindowDestruction(of: background, wasFloating: false)
        assertEquals(focus.windowOrNil?.windowId, 1)
    }
}
