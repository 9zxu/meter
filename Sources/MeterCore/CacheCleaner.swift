import Foundation

/// Caches that apps and developer tools rebuild on demand.
public enum CacheCleaner {
    /// Electron and Chromium cache folders inside each app's Application Support folder.
    public static let appCacheNames = ["Cache", "Code Cache", "GPUCache"]
    /// Apple services that keep caches outside the com.apple.* names.
    static let appleCaches: Set<String> = ["AMSDataMigratorTool", "Animoji", "AudioUnitCache", "CloudKit",
                                           "FamilyCircle", "GameKit", "GameStoreKit", "GeoServices", "PassKit",
                                           "askpermissiond", "familycircled", "mbuseragent"]
    /// Standard cache locations of common developer tools.
    static let toolCaches = [".npm/_cacache", ".cache/uv", ".cache/puppeteer", "Library/Developer/Xcode/DerivedData"]

    /// Existing cache items under `home`. Skips Apple's caches and app updates in progress (*.ShipIt).
    public static func targets(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        var urls = children(of: home.appending(path: "Library/Caches")).filter {
            let name = $0.lastPathComponent
            return !name.hasPrefix("com.apple.") && !appleCaches.contains(name) && !name.hasSuffix(".ShipIt")
        }
        for app in children(of: home.appending(path: "Library/Application Support")) {
            urls += appCacheNames.map { app.appending(path: $0) }
        }
        urls += toolCaches.map { home.appending(path: $0) }
        return urls.filter { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Bytes on disk, counting each file's allocated size.
    public static func size(of url: URL) -> UInt64 {
        let keys: Set<URLResourceKey> = [.totalFileAllocatedSizeKey, .isRegularFileKey]
        if let values = try? url.resourceValues(forKeys: keys), values.isRegularFile == true {
            return UInt64(values.totalFileAllocatedSize ?? 0)
        }
        guard let files = FileManager.default.enumerator(at: url, includingPropertiesForKeys: Array(keys)) else {
            return 0
        }
        var total: UInt64 = 0
        for case let file as URL in files {
            guard let values = try? file.resourceValues(forKeys: keys), values.isRegularFile == true else { continue }
            total += UInt64(values.totalFileAllocatedSize ?? 0)
        }
        return total
    }

    /// Removes each item; returns the bytes freed, counting partly removed folders.
    public static func clear(_ urls: [URL]) -> UInt64 {
        urls.reduce(0) { freed, url in
            let before = size(of: url)
            if (try? FileManager.default.removeItem(at: url)) != nil { return freed + before }
            return freed + before - min(before, size(of: url))
        }
    }

    private static func children(of folder: URL) -> [URL] {
        (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
    }
}
