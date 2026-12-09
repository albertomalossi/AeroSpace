@testable import AppBundle
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct HideExtraMonitorsInMenuBarTest {
    init() { setUpWorkspacesForTests() }

    @Test func testShowsPersistentWorkspaces() {
        assertTrue(isShownInMenuBar("1", focusedWorkspaceName: "6", persistentWorkspaces: ["1", "2"]))
    }

    @Test func testHidesOtherWorkspaces() {
        assertFalse(isShownInMenuBar("6", focusedWorkspaceName: "1", persistentWorkspaces: ["1", "2"]))
    }

    @Test func testShowsTheFocusedWorkspace() {
        assertTrue(isShownInMenuBar("6", focusedWorkspaceName: "6", persistentWorkspaces: ["1", "2"]))
    }

    @Test func testShowsEveryMonitorWhenOff() {
        config.hideExtraMonitorsInMenuBar = false
        assertEquals(monitorsShownInMenuBar(globalSortedMonitorInfos).count, globalSortedMonitorInfos.count)
    }
}
