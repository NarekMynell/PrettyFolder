import AppKit
import SwiftUI

/// The steps to let PrettyFolder look into Finder from macOS 27.3 on. macOS no longer asks the
/// user for an app: they add it to a list in System Settings and choose the apps it may look into,
/// Finder in this case. This small panel stays in sight meanwhile, and goes once it is done.
final class AccessGuide: NSPanel {
    private static var shown: AccessGuide?

    /// Opens the list in System Settings, with the steps beside it.
    static func show(for permission: AccessibilityPermission) {
        outsideMenus {
            let guide = shown ?? AccessGuide(permission)
            shown = guide
            guide.orderFrontRegardless()
            SystemSettings.openAccessibility()
        }
    }

    private init(_ permission: AccessibilityPermission) {
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .nonactivatingPanel], backing: .buffered, defer: true)
        let hosting = NSHostingController(rootView: AccessGuideView(permission: permission) { [weak self] in self?.close() })
        hosting.sizingOptions = [.preferredContentSize]
        contentViewController = hosting
        title = permission.name
        // Over System Settings, whichever app is in front.
        level = .floating
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isReleasedWhenClosed = false
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        // System Settings opens in the middle of the screen.
        hosting.view.layoutSubtreeIfNeeded()
        setContentSize(hosting.view.fittingSize)
        if let screen = NSScreen.main?.visibleFrame {
            setFrameTopLeftPoint(NSPoint(x: screen.maxX - frame.width - 16, y: screen.maxY - 16))
        }
    }

    override func close() {
        super.close()
        Self.shown = nil
    }
}

private struct AccessGuideView: View {
    let permission: AccessibilityPermission
    let close: () -> Void

    /// Where Finder is: not in Applications, where the others are.
    private static let finder = "/System/Library/CoreServices/Finder.app"

    var body: some View {
        Group {
            if permission.isGranted == true {
                Label("All set. Point at a folder in Finder.", systemImage: "checkmark.circle.fill")
                    .symbolRenderingMode(.multicolor)
                    .frame(maxWidth: .infinity)
                    .task {
                        try? await Task.sleep(for: .seconds(4))
                        if !Task.isCancelled { close() }
                    }
            } else {
                steps
            }
        }
        .padding(18)
        .frame(width: 320)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("Finder is the only app PrettyFolder looks into, to see which folder is under the pointer.")
                .foregroundStyle(.secondary)
            step(1) { Text("In **Privacy & Security › System & App Protection Override**, click **+** and choose **PrettyFolder**. If it's in the list already, click **ⓘ** next to it instead.") }
            step(2) { Text("Click **Choose Apps**.") }
            step(3) { Text("Click **+** and choose **Finder**. If a file window opens, press ⇧⌘G there and paste where Finder is.") }
            step(4) { Text("Change **Ask First** next to Finder to **Always**, and click **Done**.") }
            Text("If Finder can't be chosen, take PrettyFolder off the list with **−**, add it again and click **Override System Protections** instead. It still looks only into Finder.")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack {
                Button("Copy Where Finder Is") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(Self.finder, forType: .string)
                }
                Spacer()
                Button("Open System Settings") { SystemSettings.openAccessibility() }
            }
            .controlSize(.small)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func step(_ number: Int, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "\(number).")
                .monospacedDigit()
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) { content() }
        }
        .accessibilityElement(children: .contain)
    }
}
