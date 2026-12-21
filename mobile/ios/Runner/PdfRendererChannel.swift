import Flutter
import PDFKit
import UIKit

final class PdfRendererChannel {
  static let name = "eguardimmo/pdf"
  private static let maxWidth: CGFloat = 2400
  private static let maxPages = 500
  private let queue = DispatchQueue(label: "eguardimmo.pdf", qos: .userInitiated)

  static func register(messenger: FlutterBinaryMessenger) {
    let handler = PdfRendererChannel()
    FlutterMethodChannel(name: name, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in handler.handle(call, result) }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    guard let arguments = call.arguments as? [String: Any],
      let path = arguments["path"] as? String,
      let document = open(path)
    else {
      return result(
        FlutterError(code: "unreadable", message: "Document illisible", details: nil))
    }
    if document.isLocked {
      return result(FlutterError(code: "locked", message: "Document protégé", details: nil))
    }
    switch call.method {
    case "info":
      queue.async { result(self.info(document)) }
    case "render":
      guard let page = arguments["page"] as? Int, let width = arguments["width"] as? Int else {
        return result(FlutterError(code: "unreadable", message: "Arguments", details: nil))
      }
      queue.async { result(self.render(document, page: page, width: width)) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static let allowedRoots: [String] = {
    var roots = [URL(fileURLWithPath: NSTemporaryDirectory())]
    roots += FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)
    return roots.map { $0.resolvingSymlinksInPath().standardizedFileURL.path }
  }()

  private func open(_ path: String) -> PDFDocument? {
    let file = URL(fileURLWithPath: path).resolvingSymlinksInPath().standardizedFileURL
    guard Self.allowedRoots.contains(where: { file.path.hasPrefix($0 + "/") }) else {
      return nil
    }
    return PDFDocument(url: file)
  }

  private func info(_ document: PDFDocument) -> [String: Any] {
    let count = min(document.pageCount, PdfRendererChannel.maxPages)
    var sizes: [[Double]] = []
    for index in 0..<count {
      let size = document.page(at: index).map(Self.displaySize) ?? .zero
      sizes.append([Double(size.width), Double(size.height)])
    }
    return ["pages": count, "sizes": sizes]
  }

  private func render(_ document: PDFDocument, page index: Int, width: Int) -> Any {
    guard index >= 0, index < document.pageCount, let page = document.page(at: index) else {
      return FlutterError(code: "unreadable", message: "Page absente", details: nil)
    }
    let natural = Self.displaySize(page)
    guard natural.width > 0, natural.height > 0 else {
      return FlutterError(code: "unreadable", message: "Page vide", details: nil)
    }
    let target = min(max(CGFloat(width), 64), PdfRendererChannel.maxWidth)
    let size = CGSize(width: target, height: (target * natural.height / natural.width).rounded())
    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 1
    format.opaque = true
    let pageImage = page.thumbnail(of: size, for: .mediaBox)
    let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
      UIColor.white.set()
      context.fill(CGRect(origin: .zero, size: size))
      pageImage.draw(in: CGRect(origin: .zero, size: size))
    }
    guard let data = image.pngData() else {
      return FlutterError(code: "unreadable", message: "Rendu impossible", details: nil)
    }
    return FlutterStandardTypedData(bytes: data)
  }

  private static func displaySize(_ page: PDFPage) -> CGSize {
    let bounds = page.bounds(for: .mediaBox)
    return page.rotation % 180 == 0
      ? bounds.size : CGSize(width: bounds.height, height: bounds.width)
  }
}
