@testable import AppBundle
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct RerunWindowRulesOnReloadTest {
    init() { setUpWorkspacesForTests() }

    @Test func testRulesMoveOpenWindowsAndFocusStays() async {
        let workspaceA = Workspace.get(byName: "a")
        let focused = TestWindow.new(id: 1, parent: workspaceA.rootTilingContainer)
        let other = TestWindow.new(id: 2, parent: workspaceA.rootTilingContainer)
        assertEquals(focused.focusWindow(), true)

        config.onWindowDetected = [
            WindowDetectedCallback(
                matcher: .command(parseCommand("test %{window-id} = 2").cmdOrDie),
                rawRun: parseCommand("move-node-to-workspace --focus-follows-window b").cmdOrDie,
            ),
        ]

        await rerunWindowRules(for: [focused, other])

        assertEquals(other.nodeWorkspace?.name, "b")
        assertEquals(focused.nodeWorkspace?.name, "a")
        assertEquals(globalFocus.windowOrNil?.windowId, 1)
        assertEquals(globalFocus.workspace.name, "a")
    }

    @Test func testFocusFollowsMovedFocusedWindow() async {
        let workspaceA = Workspace.get(byName: "a")
        let focused = TestWindow.new(id: 1, parent: workspaceA.rootTilingContainer)
        assertEquals(focused.focusWindow(), true)

        config.onWindowDetected = [
            WindowDetectedCallback(
                matcher: .command(.empty), // true
                rawRun: parseCommand("move-node-to-workspace b").cmdOrDie,
            ),
        ]

        await rerunWindowRules(for: [focused])

        assertEquals(focused.nodeWorkspace?.name, "b")
        assertEquals(globalFocus.windowOrNil?.windowId, 1)
        assertEquals(globalFocus.workspace.name, "b")
    }
}
