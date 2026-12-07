import AppKit
import Common

// Every Monitor keeps a copy of its MonitorInfo, and rearrangeMonitors refreshes the copy only when monitors are added,
// removed or moved. The usable area (NSScreen.visibleFrame) also changes when the Dock is shown, hidden, resized or moved
// to another monitor, and the layout kept using the area from when AeroSpace started or the monitors last changed.
// With follow-usable-screen-area, every refresh session updates the copies, and a change of screen parameters starts one

@MainActor
func refreshUsableScreenAreas(_ infos: [MonitorInfo] = globalUnsortedMonitorInfos) {
    if !config.followUsableScreenArea { return }
    let pointToInfo = infos.grouped(by: { $0.rect.topLeftCorner })
    for monitor in Monitor.all {
        // A monitor that was added, removed or moved is rearrangeMonitors's job
        guard let info = pointToInfo[monitor.info.rect.topLeftCorner]?.singleOrNil() else { continue }
        monitor._info = info
    }
}

@MainActor
func initUsableScreenAreaObserver() {
    let notifName = NSApplication.didChangeScreenParametersNotification
    NotificationCenter.default.addObserver(forName: notifName, object: nil, queue: .main) { _ in
        Task.startUnstructured { @MainActor in
            if !config.followUsableScreenArea || !TrayMenuModel.shared.isEnabled { return }
            // The Dock can report its old area for a moment while it changes. A newer session cancels a pending one,
            // and the last notification carries the final area
            scheduleCancellableCompleteRefreshSession(.globalObserver(notifName.rawValue))
        }
    }
}
