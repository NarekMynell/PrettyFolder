import AppKit
import ApplicationServices
import Observation
import PrettyFolderKit
import os

/// Tracks whether PrettyFolder may use the Accessibility API, which it needs to see
/// which folder is under the pointer. Nothing else in the app depends on it.
///
/// Up to macOS 27.2 the permission is for all apps at once, and macOS asks the user for it. From
/// macOS 27.3 it can be for single apps, and Finder is the only one PrettyFolder needs. macOS no
/// longer asks then: the user adds the app to a list by hand, and `AccessGuide` says how.
///
/// macOS is never asked on the main thread. The first answer in a run, and the first after the
/// list of trusted apps changes, comes from the system's privacy service and takes as long as that
/// does (see `SystemQuestion`); everything on the main thread reads `isGranted` instead.
@Observable
final class AccessibilityPermission {
    static let shared = AccessibilityPermission(system: .current)

    /// What is asked of macOS, never on the main thread; stood in for in tests.
    struct System: Sendable {
        /// Whether the permission is given for one app at a time.
        var isForSingleApps: Bool
        /// Whether macOS says PrettyFolder may look into Finder.
        var isAllowed: @Sendable () -> Bool
        /// Whether Finder answers PrettyFolder, whatever macOS says.
        var finderAnswers: @Sendable () -> Bool
        /// Asks the user, and says whether it is allowed already.
        var askUser: @Sendable () -> Bool
    }

    /// `nil` until macOS has said.
    private(set) var isGranted: Bool?

    @ObservationIgnored private let system: System
    @ObservationIgnored private var question: SystemQuestion!
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var pollTimer: Timer?
    @ObservationIgnored private var pollDeadline = Date.distantPast
    @ObservationIgnored private var isRequesting = false
    /// Whether the next question may go to Finder too (see `finderAnswers`).
    @ObservationIgnored private let mayAskFinder = OSAllocatedUnfairLock(initialState: false)

    init(system: System) {
        self.system = system
        question = SystemQuestion("accessibility", ask: { [mayAskFinder] in
            system.isAllowed() || (mayAskFinder.withLock { may in
                defer { may = false }
                return may
            } && system.finderAnswers())
        }) { [weak self] granted in
            self?.update(granted)
        }
        // Posted whenever the list of trusted apps changes. The new state is applied a
        // moment later, so check again after a short delay.
        observers.append(DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refresh()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self?.refresh() }
            }
        })
        // That notification can be missed (or the answer can lag right after an update),
        // so look again whenever Finder comes to the front, which is when it matters.
        observers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard app?.bundleIdentifier == "com.apple.finder" else { return }
            MainActor.assumeIsolated {
                if self?.isGranted != true { self?.refresh() }
            }
        })
        // Where it is turned on or off, and coming back from there.
        observers.append(contentsOf: SystemSettings.whenLeft { [weak self] in self?.refresh(askingFinder: true) })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh(askingFinder: true) }
        })
        refresh()
    }

    /// Asks again; `then` gets the answer, a moment later. `askingFinder`: the user may have just
    /// allowed it. Once they have, a no from macOS is always checked with Finder.
    func refresh(askingFinder: Bool = false, then: ((Bool) -> Void)? = nil) {
        if askingFinder || isGranted == true { mayAskFinder.withLock { $0 = true } }
        question.refresh(then: then)
    }

    private func update(_ granted: Bool) {
        if granted != isGranted { isGranted = granted }
        if granted { stopPolling() }
    }

    /// Asks the user for it, the way this version of macOS has it. On a thread of its own like
    /// every other question: all of it goes through the same privacy service.
    func request() {
        guard !isRequesting, !TemporaryCopy.askToMove() else { return }
        isRequesting = true
        Thread { [system] in
            let granted = system.isAllowed() || system.finderAnswers() || system.askUser()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self.isRequesting = false
                    if !granted {
                        self.startPolling()
                        if system.isForSingleApps { AccessGuide.show(for: self) }
                    }
                    self.refresh(askingFinder: true)
                }
            }
        }.start()
    }

    /// The notification is not always delivered, so poll while the user is on their way to grant it.
    private func startPolling() {
        pollDeadline = Date().addingTimeInterval(180)
        guard pollTimer == nil else { return }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.refresh()
                if Date() > self.pollDeadline { self.stopPolling() }
            }
        }
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }
}

// MARK: - What it is called

extension AccessibilityPermission {
    /// Its name in the app's settings, after the one System Settings has for it.
    var name: String {
        if system.isForSingleApps { return String(localized: "Access to Finder") }
        if #available(macOS 27, *) { return String(localized: "Device Control") }
        return String(localized: "Accessibility")
    }

    /// The button that asks for it.
    var offer: String {
        if system.isForSingleApps { return String(localized: "Allow Access to Finder") }
        if #available(macOS 27, *) { return String(localized: "Allow Device Control") }
        return String(localized: "Allow Accessibility")
    }
}

// MARK: - Asking macOS

nonisolated extension AccessibilityPermission.System {
    static let current: Self = if let finderAlone { .forSingleApps(finderAlone) } else { .forAllApps }

    /// Up to macOS 27.2.
    private static let forAllApps = Self(
        isForSingleApps: false,
        isAllowed: { AXIsProcessTrusted() },
        finderAnswers: { false },
        askUser: { ask([:]) }
    )

    /// From macOS 27.3 on. `finderAlone` is the option that asks about Finder; without it the answer
    /// is yes as soon as any one app is allowed.
    private static func forSingleApps(_ finderAlone: [String: String]) -> Self {
        Self(
            isForSingleApps: true,
            isAllowed: { AXIsProcessTrustedWithOptions(finderAlone as CFDictionary) },
            // macOS can go on saying no after the user has allowed it, for as long as the app stays
            // in the background, while Finder answers already. Not for asking every second: a user
            // who chose Ask First is asked each time.
            finderAnswers: {
                guard let running = NSRunningApplication.runningApplications(withBundleIdentifier: finder).first else { return false }
                var role: CFTypeRef?
                return AXUIElementCopyAttributeValue(
                    AXUIElementCreateApplication(running.processIdentifier), kAXRoleAttribute as CFString, &role
                ) == .success
            },
            askUser: { ask(finderAlone) }
        )
    }

    private static let finder = "com.apple.finder"

    /// Looked up by name because the SDK that comes with Xcode 26, which can build the app too,
    /// doesn't have it. `nil` before macOS 27.3.
    private static let finderAlone: [String: String]? = {
        let anywhere = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let key = dlsym(anywhere, "kAXTrustedCheckOptionTargetBundleIdentifier") else { return nil }
        return [key.load(as: CFString.self) as String: finder]
    }()

    /// Up to macOS 27.2 this shows the system's prompt, which leads to System Settings. From macOS
    /// 27.3 it shows nothing, but puts PrettyFolder among the apps the list there suggests.
    private static func ask(_ options: [String: String]) -> Bool {
        forgetEarlierVersion()
        var options: [String: Any] = options
        options["AXTrustedCheckOptionPrompt"] = true
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// Takes the permission an earlier version had off the list. The releases on GitHub aren't
    /// signed with a certificate from Apple, so to macOS each one is another app: System Settings
    /// goes on showing PrettyFolder as allowed when this version isn't, and nothing says why.
    /// Not when anything at all is allowed to this version: that would go too.
    private static func forgetEarlierVersion() {
        guard !AXIsProcessTrusted(), let identifier = Bundle.main.bundleIdentifier else { return }
        _ = Subprocess.run("/usr/bin/tccutil", ["reset", "Accessibility", identifier], within: 5)
        // The privacy service passes over a request that comes right after.
        Thread.sleep(forTimeInterval: 0.5)
    }
}
