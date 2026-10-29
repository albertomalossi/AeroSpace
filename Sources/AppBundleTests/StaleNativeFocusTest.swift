@testable import AppBundle
import Testing

@Suite
struct StaleNativeFocusTest {
    // Things answers "my window is focused" after macOS has already switched to Fantastical
    @Test func testReadingIsStaleWhenTheFrontmostAppChangedDuringIt() {
        assertTrue(isNativeFocusReadingStale(frontmostPidBefore: 100, frontmostPidAfter: 200))
        assertTrue(isNativeFocusReadingStale(frontmostPidBefore: 100, frontmostPidAfter: nil))
        assertTrue(!isNativeFocusReadingStale(frontmostPidBefore: 100, frontmostPidAfter: 100))
        assertTrue(!isNativeFocusReadingStale(frontmostPidBefore: nil, frontmostPidAfter: nil))
    }
}
