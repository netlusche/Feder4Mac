import Foundation
import UniformTypeIdentifiers
import WebKit

/// Serves local images to the preview under `feder-doc://local/<absolute path>`.
///
/// The preview's base URL is the document's folder in this scheme, so relative image paths
/// resolve against the document. Only image files are served; nothing leaves the Mac.
final class DocumentFileHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "feder-doc"

    /// Base URL for a document: its folder, or the file system root for unsaved documents.
    static func baseURL(for documentURL: URL?) -> URL {
        let folder = documentURL?.deletingLastPathComponent().path(percentEncoded: false) ?? "/"
        var path = folder.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "/"
        if !path.hasSuffix("/") { path += "/" }
        return URL(string: "\(scheme)://local\(path)")!
    }

    /// The local file a `feder-doc` URL points to.
    static func fileURL(for url: URL) -> URL {
        URL(fileURLWithPath: url.path(percentEncoded: false))
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url else {
            task.didFailWithError(URLError(.badURL))
            return
        }
        let file = Self.fileURL(for: url)
        guard let type = UTType(filenameExtension: file.pathExtension), type.conforms(to: .image),
              let data = try? Data(contentsOf: file) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let response = URLResponse(url: url, mimeType: type.preferredMIMEType ?? "application/octet-stream",
                                   expectedContentLength: data.count, textEncodingName: nil)
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
