import Foundation

/// Images the share extension hands to the app, in the app group's container.
enum SharedInbox {
    static let group = "group.net.bhaley.photowagon"
    static let openURL = URL(string: "photowagon://open-shared")!

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("Inbox", isDirectory: true)
    }

    /// Copies `file` into `folder` under `name`, adding a number when the name is taken.
    @discardableResult
    static func add(_ file: URL, name: String, to folder: URL) throws -> URL {
        let fm = FileManager.default
        try fm.createDirectory(at: folder, withIntermediateDirectories: true)
        let stem = (name as NSString).deletingPathExtension, ext = (name as NSString).pathExtension
        var dest = folder.appendingPathComponent(name)
        var n = 2
        while fm.fileExists(atPath: dest.path) {
            dest = folder.appendingPathComponent(ext.isEmpty ? "\(stem) \(n)" : "\(stem) \(n).\(ext)")
            n += 1
        }
        try fm.copyItem(at: file, to: dest)
        // The copy keeps the original's date; the inbox goes by arrival.
        try fm.setAttributes([.creationDate: Date()], ofItemAtPath: dest.path)
        return dest
    }

    /// The files waiting in `folder`, oldest first.
    static func waiting(in folder: URL) -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.creationDateKey])) ?? []
        func date(_ u: URL) -> Date { (try? u.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast }
        return files.sorted { (date($0), $0.lastPathComponent) < (date($1), $1.lastPathComponent) }
    }
}
