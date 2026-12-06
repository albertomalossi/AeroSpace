@testable import AppBundle
import Common
import Testing

// The test monitor is 1920x1080 and has no gaps
@MainActor
@Suite(.serializedGlobally)
struct LongerSideSplitTest {
    init() {
        setUpWorkspacesForTests()
        config.enableLongerSideSplit = true
        config.enableNormalizationFlattenContainers = true
    }

    @Test func testSecondWindowGoesNextToTheFirst() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .window(2)]))
    }

    @Test func testSplitsTheMostRecentTileAlongItsLongerSide() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        open(3, workspace) // Tile 2 is 960x1080
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]))
        open(4, workspace) // Tile 3 is 960x540
        assertEquals(
            workspace.rootTilingContainer.layoutDescription,
            .h_tiles([.window(1), .v_tiles([.window(2), .h_tiles([.window(3), .window(4)])])]),
        )
    }

    @Test func testTheOtherWindowGetsTheTileBackOnClose() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        open(3, workspace)
        let window4 = open(4, workspace)

        window4.unbindFromParent()
        workspace.normalizeContainers()
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]))
        let stack = workspace.rootTilingContainer.children[1]
        assertEquals(stack.children[0].getWeight(.v), stack.children[1].getWeight(.v))
        assertEquals(stack.getWeight(.h), workspace.rootTilingContainer.children[0].getWeight(.h))
    }

    @Test func testSplitsTheMostRecentTileWhenAFloatingWindowIsFocused() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        TestWindow.new(id: 10, parent: workspace.floatingWindowsContainer) // Most recent
        open(3, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]))
    }

    @Test func testSplitsTheFocusedTile() {
        let workspace = Workspace.get(byName: name)
        let window1 = open(1, workspace)
        open(2, workspace)
        window1.markAsMostRecentChild()
        open(3, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.v_tiles([.window(1), .window(3)]), .window(2)]))
    }

    @Test func testSplitsTheFocusedTileEvenIfAnotherWindowIsMoreRecent() {
        let workspace = Workspace.get(byName: name)
        let window1 = open(1, workspace)
        open(2, workspace)
        assertTrue(window1.focusWindow())
        workspace.rootTilingContainer.children[1].markAsMostRecentChild() // E.g. an unhidden app's window was bound
        open(3, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.v_tiles([.window(1), .window(3)]), .window(2)]))
    }

    @Test func testAccordionGetsASibling() {
        let workspace = Workspace.get(byName: name)
        workspace.rootTilingContainer.apply {
            TestWindow.new(id: 1, parent: $0)
            TestWindow.new(id: 2, parent: $0)
            $0.layout = .accordion
        }
        open(3, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_accordion([.window(1), .window(2), .window(3)]))
    }

    @Test func testLoneTileTakesTheOrientationOfTheWorkspace() {
        let workspace = Workspace.get(byName: name)
        workspace.rootTilingContainer.changeOrientation(.v)
        open(1, workspace)
        open(2, workspace)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .window(2)]))
    }

    @Test func testFloatingWindowMadeTilingSplitsTheMostRecentTile() async {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        let panel = TestWindow.new(id: 3, parent: workspace.floatingWindowsContainer)
        assertTrue(panel.focusWindow())

        await parseCommand("layout tiling").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(3)])]))
    }

    @Test func testWindowMovedToAHiddenWorkspaceSplitsItsMostRecentTile() async {
        let source = Workspace.get(byName: name)
        let destination = Workspace.get(byName: "hidden")
        open(1, destination)
        open(2, destination)
        open(10, source)
        let moved = open(11, source)
        assertTrue(moved.focusWindow())
        assertTrue(!destination.isVisible)

        await parseCommand("move-node-to-workspace hidden").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(destination.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.window(2), .window(11)])]))
        assertEquals(source.rootTilingContainer.layoutDescription, .h_tiles([.window(10)]))
    }

    @Test func testWindowMovedToAnEmptyWorkspace() async {
        let source = Workspace.get(byName: name)
        open(10, source)
        let moved = open(11, source)
        assertTrue(moved.focusWindow())

        await parseCommand("move-node-to-workspace empty").cmdOrDie.run(.defaultEnv, .emptyStdin)
        assertEquals(Workspace.get(byName: "empty").rootTilingContainer.layoutDescription, .h_tiles([.window(11)]))
    }

    @Test func testDropNearTheBottomOfATileSplitsIt() {
        let workspace = Workspace.get(byName: name)
        let window1 = open(1, workspace)
        open(2, workspace)
        let window3 = open(3, workspace) // 960,540 960x540

        dropTilingWindow(window1, onto: window3, at: Point(x: 1440, y: 1060))
        assertEquals(
            workspace.rootTilingContainer.layoutDescription,
            .h_tiles([.v_tiles([.window(2), .v_tiles([.window(3), .window(1)])])]),
        )
    }

    @Test func testDropNearTheLeftOfATileSplitsIt() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        let window2 = open(2, workspace)
        let window3 = open(3, workspace) // 960,540 960x540

        dropTilingWindow(window2, onto: window3, at: Point(x: 980, y: 810))
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(1), .v_tiles([.h_tiles([.window(2), .window(3)])])]))
    }

    @Test func testDropInTheCenterOfATileSwaps() {
        let workspace = Workspace.get(byName: name)
        let window1 = open(1, workspace)
        open(2, workspace)
        let window3 = open(3, workspace)

        dropTilingWindow(window1, onto: window3, at: Point(x: 1440, y: 810))
        assertEquals(workspace.rootTilingContainer.layoutDescription, .h_tiles([.window(3), .v_tiles([.window(2), .window(1)])]))
    }

    @Test func testComputedLayoutRect() {
        let workspace = Workspace.get(byName: name)
        open(1, workspace)
        open(2, workspace)
        let window3 = open(3, workspace)
        let rect = window3.computedLayoutRect.orDie()
        assertEquals([rect.topLeftX, rect.topLeftY, rect.width, rect.height], [960, 540, 960, 540])
    }

    @Test func testDisabledKeepsUpstreamInsertion() {
        config.enableLongerSideSplit = false
        let workspace = Workspace.get(byName: name)
        workspace.rootTilingContainer.apply {
            TestWindow.new(id: 1, parent: $0)
            TestWindow.new(id: 2, parent: $0)
        }
        assertNil(workspace.rootTilingContainer.children.first { $0 is TilingContainer })
    }
}

/// Binds a new window the way a newly detected tiling window is bound
@discardableResult
@MainActor
private func open(_ id: OpaqueWindowId, _ workspace: Workspace) -> TestWindow {
    let window = TestWindow.new(id: id, parent: macosPopupWindowsContainer)
    window.unbindFromParent()
    let binding = workspace.prepareLongerSideSplit()
    window.bind(to: binding.parent, adaptiveWeight: binding.adaptiveWeight, index: binding.index)
    return window
}
