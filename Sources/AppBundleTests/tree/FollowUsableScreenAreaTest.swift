@testable import AppBundle
import AppKit
import Testing

@MainActor
@Suite(.serializedGlobally)
struct FollowUsableScreenAreaTest {
    init() { setUpWorkspacesForTests() }

    @Test func testKeepsTheOldUsableAreaByDefault() {
        defer { refreshUsableScreenAreas() }
        let before = globalFocus.workspace.workspaceMonitorInfo.visibleRect
        refreshUsableScreenAreas([dockOnTheRightMonitor])
        assertEquals(globalFocus.workspace.workspaceMonitorInfo.visibleRect.width, before.width)
    }

    @Test func testFollowsTheNewUsableArea() {
        config.followUsableScreenArea = true
        defer { refreshUsableScreenAreas() }
        refreshUsableScreenAreas([dockOnTheRightMonitor])
        assertEquals(globalFocus.workspace.workspaceMonitorInfo.visibleRect.width, 1900)
        assertEquals(globalFocus.workspace.workspaceMonitorInfo.visibleRectPaddedByOuterGaps.width, 1900)
    }

    @Test func testIgnoresMovedMonitors() {
        config.followUsableScreenArea = true
        defer { refreshUsableScreenAreas() }
        refreshUsableScreenAreas([movedMonitor])
        assertEquals(globalFocus.workspace.workspaceMonitorInfo.visibleRect.width, 1920)
    }
}

private struct TestMonitorInfo: MonitorInfo {
    let monitorAppKitNsScreenScreensId = 1
    let name = "Test Monitor"
    let rect: Rect
    let visibleRect: Rect
    var width: CGFloat { rect.width }
    var height: CGFloat { rect.height }
    let isMain = true
}

private let dockOnTheRightMonitor = TestMonitorInfo(
    rect: Rect(topLeftX: 0, topLeftY: 0, width: 1920, height: 1080),
    visibleRect: Rect(topLeftX: 0, topLeftY: 0, width: 1900, height: 1080),
)

private let movedMonitor = TestMonitorInfo(
    rect: Rect(topLeftX: 100, topLeftY: 0, width: 1920, height: 1080),
    visibleRect: Rect(topLeftX: 100, topLeftY: 0, width: 1900, height: 1080),
)
