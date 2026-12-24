import DiskArbitration
import Foundation

/// Lets a disk go when it is ejected in the middle of a search. A folder being read keeps its disk
/// in use, and on a slow one (a USB stick with exFAT, say) a search is reading nearly all the time:
/// ejecting it was refused, with PrettyFolder given as the reason. macOS asks every app before it
/// takes a disk away. The answer waits here for the read under way, and no other one starts.
final class DiskReads: @unchecked Sendable {
    static let shared = DiskReads()

    /// How long a search keeps off a disk macOS has asked about. If the disk is still there then,
    /// something else has kept it, and the search goes on.
    private static let pause: TimeInterval = 5
    /// The longest macOS is kept waiting. It gives an app 10 seconds to answer.
    private static let patience: TimeInterval = 5

    private let session = DASessionCreate(nil)
    private let condition = NSCondition()
    /// By where a disk is mounted: the reads under way, and until when no other one starts.
    private var underWay: [String: Int] = [:]
    private var leaving: [String: Date] = [:]

    private init() {
        guard let session else { return }
        DARegisterDiskUnmountApprovalCallback(session, nil, { disk, _ in
            let description = DADiskCopyDescription(disk) as? [String: Any]
            if let volume = description?[kDADiskDescriptionVolumePathKey as String] as? URL {
                DiskReads.shared.makeWay(on: volume.path)
            }
            return nil
        }, nil)
        DASessionSetDispatchQueue(session, DispatchQueue(label: "com.narekmynell.PrettyFolder.eject", qos: .userInitiated))
    }

    /// Does `work`, a short read on the disk mounted at `mount`, once the disk isn't on its way out.
    func perform(on mount: String, _ work: () -> Void) {
        condition.lock()
        while let until = leaving[mount], until > Date() { condition.wait(until: until) }
        underWay[mount, default: 0] += 1
        condition.unlock()
        work()
        condition.lock()
        underWay[mount, default: 1] -= 1
        condition.broadcast()
        condition.unlock()
    }

    private func makeWay(on mount: String) {
        condition.lock()
        defer { condition.unlock() }
        leaving[mount] = Date(timeIntervalSinceNow: Self.pause)
        let deadline = Date(timeIntervalSinceNow: Self.patience)
        while underWay[mount, default: 0] > 0, condition.wait(until: deadline) {}
    }

    /// Where the disk `item` is on is mounted.
    static func mount(of item: URL) -> String? {
        item.withUnsafeFileSystemRepresentation { path in
            var disk = statfs()
            guard let path, statfs(path, &disk) == 0 else { return nil }
            return withUnsafeBytes(of: disk.f_mntonname) { name in
                name.baseAddress.map { String(cString: $0.assumingMemoryBound(to: CChar.self)) }
            }
        }
    }
}
