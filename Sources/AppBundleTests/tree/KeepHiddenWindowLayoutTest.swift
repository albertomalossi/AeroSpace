@testable import AppBundle
import Common
import Foundation
import Testing

@MainActor
@Suite(.serializedGlobally)
struct KeepHiddenWindowLayoutTest {
    init() {
        setUpWorkspacesForTests()
        resetClosedWindowsCache()
    }

    /// A tiling window of a hidden app, cached, then re-detected as a new window (the screen was locked)
    private func restoreHiddenTilingWindow() async throws -> (Window, Workspace) {
        let a = Workspace.get(byName: "a")
        let b = Workspace.get(byName: "b")
        TestWindow.new(id: 1, parent: a.rootTilingContainer)
        let hidden = TestWindow.new(id: 2, parent: a.macOsNativeHiddenAppsWindowsContainer)
        hidden.layoutReason = .macos(prevParentKind: .tilingContainer)

        cacheClosedWindowIfNeeded()
        hidden.layoutReason = .standard
        hidden.bind(to: b.rootTilingContainer, adaptiveWeight: 1, index: INDEX_BIND_LAST)

        assertTrue(try await restoreClosedWindowsCacheIfNeeded(newlyDetectedWindow: hidden))
        return (hidden, a)
    }

    @Test func testRestoresHiddenWindowsAsFloatingByDefault() async throws {
        defer { resetClosedWindowsCache() }
        let (window, a) = try await restoreHiddenTilingWindow()
        assertTrue(window.parent === a.floatingWindowsContainer)
        assertEquals(window.layoutReason, .standard)
    }

    @Test func testKeepsTheLayoutOfHiddenWindows() async throws {
        config.keepHiddenWindowLayout = true
        defer { resetClosedWindowsCache() }
        let (window, a) = try await restoreHiddenTilingWindow()
        assertTrue(window.parent === a.macOsNativeHiddenAppsWindowsContainer)
        assertEquals(window.layoutReason, .macos(prevParentKind: .tilingContainer))
    }

    @Test func testKeepsTheLayoutOfFullscreenWindows() async throws {
        config.keepHiddenWindowLayout = true
        defer { resetClosedWindowsCache() }
        let a = Workspace.get(byName: "a")
        let b = Workspace.get(byName: "b")
        let fullscreen = TestWindow.new(id: 1, parent: a.macOsNativeFullscreenWindowsContainer)
        fullscreen.layoutReason = .macos(prevParentKind: .floatingWindowsContainer)

        cacheClosedWindowIfNeeded()
        fullscreen.layoutReason = .standard
        fullscreen.bind(to: b.rootTilingContainer, adaptiveWeight: 1, index: INDEX_BIND_LAST)

        assertTrue(try await restoreClosedWindowsCacheIfNeeded(newlyDetectedWindow: fullscreen))
        assertTrue(fullscreen.parent === a.macOsNativeFullscreenWindowsContainer)
        assertEquals(fullscreen.layoutReason, .macos(prevParentKind: .floatingWindowsContainer))
    }
}
