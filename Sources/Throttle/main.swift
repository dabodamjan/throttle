import AppKit
import SwiftUI
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var detailPanel: DetailPanelWindow!
    private let store = UsageStore()
    private let selection = SelectionModel()
    private var cancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "gauge.medium", accessibilityDescription: "Throttle")
            button.imagePosition = .imageLeading
            button.action = #selector(statusItemClicked)
            button.target = self
        }

        detailPanel = DetailPanelWindow(store: store, selection: selection)

        updateStatusTitle()
        cancellable = store.$items.receive(on: DispatchQueue.main).sink { [weak self] _ in
            self?.updateStatusTitle()
        }
    }

    // One segment per configured Claude account, in account order (main · B ·
    // C), each a live session percent tinted by its own status color — or a
    // dim "—" when that account's live numbers couldn't be fetched. Only live
    // API numbers are ever shown as a percent; there is no estimated fallback.
    private func updateStatusTitle() {
        guard let button = statusItem.button else { return }
        let font = NSFont.menuBarFont(ofSize: 0)
        let claudeItems = store.items.filter { $0.tool.isClaudeAccount && $0.configured }
        guard !claudeItems.isEmpty else {
            button.attributedTitle = NSAttributedString(string: "")
            return
        }

        let title = NSMutableAttributedString(string: " ")
        for (index, item) in claudeItems.enumerated() {
            if index > 0 {
                title.append(NSAttributedString(
                    string: "·",
                    attributes: [.foregroundColor: NSColor.tertiaryLabelColor, .font: font]
                ))
            }
            if item.available, let percent = item.sessionPercent {
                title.append(NSAttributedString(
                    string: "\(Int((percent * 100).rounded()))%",
                    attributes: [.foregroundColor: NSColor(StatusColor.forPercent(percent)), .font: font]
                ))
            } else {
                title.append(NSAttributedString(
                    string: "—",
                    attributes: [.foregroundColor: NSColor.tertiaryLabelColor, .font: font]
                ))
            }
        }
        button.attributedTitle = title
    }

    @objc private func statusItemClicked() {
        guard let button = statusItem.button else { return }
        if detailPanel.isShown {
            detailPanel.hide()
        } else {
            store.refresh()
            detailPanel.show(relativeTo: button.bounds, of: button)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
