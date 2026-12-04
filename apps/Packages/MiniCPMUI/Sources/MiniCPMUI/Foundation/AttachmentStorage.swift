import Foundation
import MiniCPMCore
import UniformTypeIdentifiers

/// Persists picked, dropped, or pasted attachments inside the app's own folder (excluded from system backup).
public enum AttachmentStorage {
    public static func store(data: Data, name: String, kind: Attachment.Kind) throws -> Attachment {
        try FileManager.default.createDirectory(at: AppPaths.attachments, withIntermediateDirectories: true)
        let stored = "\(UUID().uuidString)-\(name)"
        try data.write(to: AppPaths.attachments.appending(path: stored), options: .atomic)
        return Attachment(kind: kind, name: name, byteCount: Int64(data.count), storedFileName: stored)
    }

    public static func store(pickedFile url: URL) throws -> Attachment {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let type = (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType
        let kind: Attachment.Kind = type?.conforms(to: .image) == true ? .image : type?.conforms(to: .movie) == true ? .video : .file
        return try store(data: Data(contentsOf: url), name: url.lastPathComponent, kind: kind)
    }
}
