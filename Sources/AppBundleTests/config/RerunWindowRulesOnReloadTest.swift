@testable import AppBundle
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct RerunWindowRulesOnReloadTest {
    init() { setUpWorkspacesForTests() }

    @Test func testWindowsKeepTheirWorkspaceAndFocusStays() async {
        let workspaceA = Workspace.get(byName: "a")
        let first = TestWindow.new(id: 1, parent: workspaceA.rootTilingContainer)
        let focused = TestWindow.new(id: 2, parent: workspaceA.rootTilingContainer)
        assertEquals(focused.focusWindow(), true)

        config.onWindowDetected = [
            WindowDetectedCallback(
                matcher: .command(.empty), // true
                rawRun: parseCommand("move-node-to-workspace --focus-follows-window b").cmdOrDie,
            ),
        ]

        await rerunWindowRules(for: [first, focused])

        assertEquals(workspaceA.rootTilingContainer.children.map { ($0 as? Window)?.windowId }, [1, 2])
        assertEquals(globalFocus.windowOrNil?.windowId, 2)
        assertEquals(globalFocus.workspace.name, "a")
    }

    @Test func testOtherCommandsOfTheRuleStillRun() async {
        let workspaceA = Workspace.get(byName: "a")
        let tiled = TestWindow.new(id: 1, parent: workspaceA.rootTilingContainer)
        let floating = TestWindow.new(id: 2, parent: workspaceA.rootTilingContainer)
        assertEquals(tiled.focusWindow(), true)

        config.onWindowDetected = [
            WindowDetectedCallback(
                matcher: .command(parseCommand("test %{window-id} = 2").cmdOrDie),
                rawRun: parseCommand("move-node-to-workspace b && layout floating").cmdOrDie,
            ),
        ]

        await rerunWindowRules(for: [tiled, floating])

        assertTrue(floating.parent === workspaceA.floatingWindowsContainer)
        assertEquals(workspaceA.rootTilingContainer.children.map { ($0 as? Window)?.windowId }, [1])
        assertEquals(globalFocus.windowOrNil?.windowId, 1)
    }
}
