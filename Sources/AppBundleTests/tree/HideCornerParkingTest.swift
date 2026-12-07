@testable import AppBundle
import AppKit
import Testing

@MainActor
@Suite(.serializedGlobally)
struct HideCornerParkingTest {
    init() { setUpWorkspacesForTests() }

    @Test func testParksInsideVisibleRectByDefault() {
        assertEquals(dockOnTheRightMonitor.hideCornerParkingRect.maxX, 1900)
    }

    @Test func testParksAtScreenEdgeWithCover() {
        config.coverHideCorner = true
        assertEquals(dockOnTheRightMonitor.hideCornerParkingRect.maxX, 1920)
    }

    @Test func testCoverSitsAtScreenEdgeNextToDock() {
        config.coverHideCorner = true
        let frame = HideCornerOccluder.occluderAppKitFrame(
            for: dockOnTheRightMonitor,
            corner: .bottomRightCorner,
            mainMonitorHeight: 1080,
        )
        assertEquals(frame, NSRect(x: 1918, y: 0, width: 2, height: 128))
    }

    @Test func testIgnoresTheDockSideByDefault() {
        assertEquals(dockOnTheRightMonitor.hideCornerDockPenalty(.bottomRightCorner), 0)
    }

    @Test func testAvoidsTheDockSideWithCover() {
        config.coverHideCorner = true
        assertEquals(dockOnTheRightMonitor.hideCornerDockPenalty(.bottomRightCorner), 1)
        assertEquals(dockOnTheRightMonitor.hideCornerDockPenalty(.bottomLeftCorner), 0)
    }
}

private struct TestMonitorInfo: MonitorInfo {
    let monitorAppKitNsScreenScreensId = 1
    let name = "Dock on the right"
    let rect = Rect(topLeftX: 0, topLeftY: 0, width: 1920, height: 1080)
    let visibleRect = Rect(topLeftX: 0, topLeftY: 25, width: 1900, height: 1055)
    var width: CGFloat { rect.width }
    var height: CGFloat { rect.height }
    let isMain = true
}

private let dockOnTheRightMonitor = TestMonitorInfo()
