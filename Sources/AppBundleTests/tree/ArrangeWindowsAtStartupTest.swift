@testable import AppBundle
import Common
import Testing

@MainActor
@Suite(.serializedGlobally)
struct ArrangeWindowsAtStartupTest {
    init() { setUpWorkspacesForTests() }

    private func row(_ count: Int) -> Workspace {
        let workspace = Workspace.get(byName: "a")
        for id in 1 ... count {
            TestWindow.new(id: OpaqueWindowId(UInt64(id)), parent: workspace.rootTilingContainer)
        }
        return workspace
    }

    @Test func testFourWindowsBecomeQuadrants() {
        let workspace = row(4) // The test monitor is 1920x1080
        arrangeByLongerSideSplits(workspace)
        assertEquals(
            workspace.rootTilingContainer.layoutDescription,
            .h_tiles([.v_tiles([.window(1), .window(2)]), .v_tiles([.window(3), .window(4)])]),
        )
    }

    @Test func testThreeWindows() {
        let workspace = row(3)
        arrangeByLongerSideSplits(workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]))
    }

    @Test func testFiveWindows() {
        let workspace = row(5)
        arrangeByLongerSideSplits(workspace)
        assertEquals(
            workspace.rootTilingContainer.layoutDescription,
            .h_tiles([.v_tiles([.window(1), .window(2)]), .v_tiles([.window(3), .h_tiles([.window(4), .window(5)])])]),
        )
    }

    @Test func testLeavesTwoWindowsAndNestedTreesAlone() {
        let two = row(2)
        arrangeByLongerSideSplits(two)
        assertEquals(two.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .window(2)]))

        let nested = Workspace.get(byName: "nested")
        nested.rootTilingContainer.apply {
            TestWindow.new(id: 3, parent: $0)
            TestWindow.new(id: 4, parent: $0)
            TilingContainer.newVTiles(parent: $0, adaptiveWeight: 1).apply {
                TestWindow.new(id: 5, parent: $0)
                TestWindow.new(id: 6, parent: $0)
            }
        }
        let before = nested.rootTilingContainer.layoutDescription
        arrangeByLongerSideSplits(nested)
        assertEquals(nested.rootTilingContainer.layoutDescription, before)
    }

    @Test func testNeedsEnableLongerSideSplit() {
        let workspace = row(4)
        arrangeWindowsFoundAtStartup()
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .window(2), .window(3), .window(4)]))
    }
}
