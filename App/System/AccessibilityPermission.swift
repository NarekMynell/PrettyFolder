import AppKit
import ApplicationServices
import Observation
import PrettyFolderKit

/// Tracks whether PrettyFolder may use the Accessibility API, which it needs to see
/// which folder is under the pointer. Nothing else in the app depends on it.
///
/// Up to macOS 27.2 the permission is for all apps at once, and macOS asks the user for it. From
/// macOS 27.3 it can be for single apps, and Finder is the only one PrettyFolder needs. macOS no
/// longer asks then: the user adds the app to a list by hand, and `AccessGuide` says how.
///
/// Until it is granted, Finder must not be asked anything: an app that has turned another one down
/// can go on doing so after the user has allowed it, until that one is opened again.
///
/// macOS is never asked on the main thread: the answer takes as long as the system's privacy
/// service does (see `SystemQuestion`). Everything on the main thread reads `isGranted` instead.
@Observable
final class AccessibilityPermission {
    static let shared = AccessibilityPermission(system: .current)

    /// What is asked of macOS, never on the main thread; stood in for in tests.
    struct System: Sendable {
        /// Whether the permission is given for one app at a time.
        var isForSingleApps: Bool
        /// Whether PrettyFolder may look into Finder. Takes as long as macOS does to say.
        var isAllowed: @Sendable () -> Bool
        /// Has macOS ask the user for it, as far as macOS does that.
        var askUser: @Sendable () -> Outcome
    }

    /// What came of having macOS ask the user.
    enum Outcome {
        /// Nothing to ask: it is allowed.
        case allowed
        /// macOS shows its prompt, which leads to the list in System Settings.
        case prompted
        /// macOS shows nothing. The user has to be led to the list.
        case leftToUs
    }

    /// `nil` until macOS has said.
    private(set) var isGranted: Bool?

    @ObservationIgnored private let system: System
    @ObservationIgnored private var question: SystemQuestion!
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var pollTimer: Timer?
    @ObservationIgnored private var pollDeadline = Date.distantPast
    @ObservationIgnored private var isRequesting = false
    @ObservationIgnored private var refusedAt = -TimeInterval.infinity

    init(system: System) {
        self.system = system
        question = SystemQuestion("accessibility", ask: system.isAllowed) { [weak self] granted in
            self?.update(granted)
        }
        // Posted when the list of trusted apps is about to change. The new state is applied a
        // moment later, so check again after a short delay.
        observers.append(DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refresh()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self?.refresh() }
            }
        })
        // That can be missed, or come long before the user has confirmed the change, so look
        // again whenever Finder comes to the front, which is when it matters.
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
        observers.append(contentsOf: SystemSettings.whenLeft { [weak self] in self?.refresh() })
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        })
        refresh()
    }

    /// Asks again; `then` gets the answer, a moment later.
    func refresh(then: ((Bool) -> Void)? = nil) {
        question.refresh(then: then)
    }

    /// Finder has turned PrettyFolder down, so the permission may be gone: one given until the next
    /// day ends without a word from macOS. Not looked into for every move of the pointer.
    func finderRefused() {
        let now = ProcessInfo.processInfo.systemUptime
        guard isGranted == true, now - refusedAt > 5 else { return }
        refusedAt = now
        refresh { [weak self] granted in
            // macOS may be asking the user about it at this moment.
            if !granted { self?.startPolling() }
        }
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
            let outcome = system.askUser()
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self.isRequesting = false
                    if outcome == .allowed { return self.refresh() }
                    if outcome == .leftToUs {
                        if system.isForSingleApps { AccessGuide.show(for: self) } else { SystemSettings.openAccessibility() }
                    }
                    self.startPolling()
                }
            }
        }.start()
    }

    /// The notification is not always delivered, so poll while the user is on their way to grant it.
    private func startPolling() {
        pollDeadline = Date().addingTimeInterval(180)
        guard pollTimer == nil else { return }
        pollTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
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
    static let current = Self(
        isForSingleApps: AccessibilityCheck.finderAlone != nil,
        isAllowed: {
            // Not held up for good, should macOS not come back to the one before.
            let isItsTurn = oneAtATime.lock(before: Date(timeIntervalSinceNow: 30))
            let answer = AccessibilityCheck.finder.ask()
            if isItsTurn { oneAtATime.unlock() }
            return answer ?? AccessibilityCheck.finder.answer()
        },
        askUser: {
            oneAtATime.withLock {
                guard let isAllowed = AccessibilityCheck.finder.ask() else { return .leftToUs }
                if isAllowed { return .allowed }
                let isOffTheList = forgetEarlierVersion()
                let prompt: [String: Any] = ["AXTrustedCheckOptionPrompt": true]
                if let finderAlone = AccessibilityCheck.finderAlone {
                    // Shows nothing, but puts PrettyFolder among the apps the list suggests.
                    _ = AXIsProcessTrustedWithOptions(prompt as CFDictionary)
                    // If the user chose Finder with Ask First, this is where macOS asks them.
                    _ = AXIsProcessTrustedWithOptions(prompt.merging(finderAlone) { $1 } as CFDictionary)
                    return .leftToUs
                }
                // Shows the system's prompt, but only for an app that isn't in the list, and that
                // isn't allowed as far as it has heard itself.
                guard isOffTheList, !AXIsProcessTrustedWithOptions(prompt as CFDictionary) else { return .leftToUs }
                // The prompt comes up a moment after the call.
                Thread.sleep(forTimeInterval: 1)
                return .prompted
            }
        }
    )

    /// Held while macOS is asked something. Even an app that only asks whether it is allowed is put
    /// in the list, turned off, and between `forgetEarlierVersion` and the prompt that would keep
    /// the prompt from showing.
    private static let oneAtATime = NSLock()

    /// Takes the permission an earlier version had off the list. The releases on GitHub aren't
    /// signed with a certificate from Apple, so to macOS each one is another app: System Settings
    /// goes on showing PrettyFolder as allowed when this version isn't, and nothing says why.
    /// Not when anything at all is allowed to this version, or macOS doesn't say: that would go too.
    private static func forgetEarlierVersion() -> Bool {
        guard AccessibilityCheck.anyApp.ask() == false, let identifier = Bundle.main.bundleIdentifier,
              Subprocess.run("/usr/bin/tccutil", ["reset", "Accessibility", identifier], within: 5)?.status == 0
        else { return false }
        if AccessibilityCheck.finderAlone != nil {
            // The apps chosen one by one are on a list of their own.
            _ = Subprocess.run("/usr/bin/tccutil", ["reset", "AccessibilityPerTarget", identifier], within: 5)
        }
        // The privacy service passes over a request that comes right after.
        Thread.sleep(forTimeInterval: 0.5)
        return true
    }
}

/// A question about the permission that PrettyFolder runs itself for a moment to ask (see
/// `main.swift`). macOS answers a running app from what that app last heard, which can stay wrong
/// for good: System Settings tells apps about a change while the user still has to confirm it with
/// Touch ID, and one that asks just then keeps the old answer. A new process hears how it is.
nonisolated enum AccessibilityCheck: String {
    /// Whether PrettyFolder may look into Finder.
    case finder = "--may-look-into-finder"
    /// Whether it may look into any app, even if the user is asked each time.
    case anyApp = "--may-look-into-any-app"

    private static let yes: Int32 = 20
    private static let no: Int32 = 21

    /// In the process run to ask: gives the answer as its exit status, and ends there.
    static func answerIfAsked() {
        guard let check = CommandLine.arguments.dropFirst().first.flatMap(Self.init) else { return }
        exit(check.answer() ? yes : no)
    }

    /// In the app: runs that process. `nil` if it can't be run, or macOS takes too long.
    func ask() -> Bool? {
        guard let executable = Self.executable else { return nil }
        switch Subprocess.run(executable, [rawValue], within: 5)?.status {
        case Self.yes: return true
        case Self.no: return false
        default: return nil
        }
    }

    /// What the process this runs in hears, however long that takes.
    fileprivate func answer() -> Bool {
        guard self == .finder, let finderAlone = Self.finderAlone else { return AXIsProcessTrusted() }
        return AXIsProcessTrustedWithOptions(finderAlone as CFDictionary)
    }

    /// The app's executable where it is now: the app may have been moved since it was opened.
    private static var executable: String? {
        var path = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(getpid(), &path, UInt32(path.count))
        return length > 0 ? String(decoding: path.prefix(Int(length)), as: UTF8.self) : Bundle.main.executablePath
    }

    /// From macOS 27.3, the option that asks about Finder; `nil` before that. Without it the answer
    /// is yes as soon as any one app is allowed. Looked up by name because the SDK that comes with
    /// Xcode 26, which can build the app too, doesn't have it.
    static let finderAlone: [String: String]? = {
        let anywhere = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        guard let key = dlsym(anywhere, "kAXTrustedCheckOptionTargetBundleIdentifier") else { return nil }
        return [key.load(as: CFString.self) as String: "com.apple.finder"]
    }()
}
