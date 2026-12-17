import AppKit
import Defaults
import Foundation

enum BatchPasteStrategy: Equatable {
  case imageFiles
  case combinedText
  case sequentialPaste
}

@MainActor
final class BatchPasteManager {
  static let shared = BatchPasteManager()

  static let imageFileExtensions: Set<String> = [
    "png", "jpg", "jpeg", "gif", "tiff", "tif", "heic", "heif", "webp", "bmp"
  ]

  private var sequentialPasteTask: Task<Void, Never>?

  private var tempBatchDirectory: URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("MaccyBatchPaste", isDirectory: true)
  }

  // MARK: - Classification (Pure / Testable)

  static func isImageItem(_ item: HistoryItem) -> Bool {
    if item.imageData != nil {
      return true
    }

    let urls = item.fileURLs
    guard !urls.isEmpty else { return false }
    return urls.allSatisfy { imageFileExtensions.contains($0.pathExtension.lowercased()) }
  }

  static func isTextItem(_ item: HistoryItem) -> Bool {
    guard !isImageItem(item), item.fileURLs.isEmpty else {
      return false
    }
    return item.text != nil || item.rtf != nil || item.html != nil || !item.title.isEmpty
  }

  static func classify(items: [HistoryItem]) -> BatchPasteStrategy {
    guard !items.isEmpty else { return .sequentialPaste }

    if items.allSatisfy(isImageItem) {
      return .imageFiles
    }

    if items.allSatisfy(isTextItem) {
      return .combinedText
    }

    return .sequentialPaste
  }

  static func plainText(for item: HistoryItem) -> String {
    if let text = item.text, !text.isEmpty {
      return text
    }
    if let rtf = item.rtf, !rtf.string.isEmpty {
      return rtf.string
    }
    if let html = item.html, !html.string.isEmpty {
      return html.string
    }
    return item.title
  }

  static func combineText(items: [HistoryItem], separator: String = "\n") -> String {
    items.map(plainText(for:)).joined(separator: separator)
  }

  static func pngData(for item: HistoryItem) -> Data? {
    if let pngContent = item.contents.first(where: {
      NSPasteboard.PasteboardType($0.type) == .png
    })?.value {
      return pngContent
    }

    guard let rawData = item.imageData else { return nil }
    if let bitmapRep = NSBitmapImageRep(data: rawData),
       let png = bitmapRep.representation(using: .png, properties: [:]) {
      return png
    }

    guard let image = NSImage(data: rawData),
          let tiff = image.tiffRepresentation,
          let bitmapRep = NSBitmapImageRep(data: tiff) else {
      return nil
    }
    return bitmapRep.representation(using: .png, properties: [:])
  }

  static func makeTimestamp(date: Date = .now) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyyMMdd_HHmmss"
    return formatter.string(from: date)
  }

  static func uniqueFileURL(in directory: URL, baseName: String, ext: String) -> URL {
    let fileManager = FileManager.default
    let sanitizedBase = baseName.isEmpty ? "Maccy_Item" : baseName
    let suffix = ext.isEmpty ? "" : ".\(ext)"

    var candidate = directory.appendingPathComponent("\(sanitizedBase)\(suffix)")
    var counter = 2
    while fileManager.fileExists(atPath: candidate.path) {
      candidate = directory.appendingPathComponent("\(sanitizedBase)_\(counter)\(suffix)")
      counter += 1
    }
    return candidate
  }

  static func prepareImageFileURLs(
    for items: [HistoryItem],
    in directory: URL,
    timestamp: String? = nil
  ) throws -> [URL] {
    let fileManager = FileManager.default
    try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

    let stamp = timestamp ?? makeTimestamp()
    var resultURLs: [URL] = []

    for (index, item) in items.enumerated() {
      let existingFileURLs = item.fileURLs.filter { url in
        url.isFileURL &&
          imageFileExtensions.contains(url.pathExtension.lowercased()) &&
          fileManager.fileExists(atPath: url.path)
      }

      if !existingFileURLs.isEmpty {
        resultURLs.append(contentsOf: existingFileURLs)
        continue
      }

      guard let data = pngData(for: item) else { continue }
      let baseName = String(format: "Maccy_%@_%02d", stamp, index + 1)
      let fileURL = uniqueFileURL(in: directory, baseName: baseName, ext: "png")
      try data.write(to: fileURL, options: .atomic)
      resultURLs.append(fileURL)
    }

    return resultURLs
  }

  static func export(
    items: [HistoryItem],
    to directory: URL,
    timestamp: String? = nil
  ) throws -> [URL] {
    let fileManager = FileManager.default
    try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

    let stamp = timestamp ?? makeTimestamp()
    var exportedURLs: [URL] = []

    for (index, item) in items.enumerated() {
      let existingFiles = item.fileURLs.filter { $0.isFileURL && fileManager.fileExists(atPath: $0.path) }
      if !existingFiles.isEmpty {
        for sourceURL in existingFiles {
          let baseName = sourceURL.deletingPathExtension().lastPathComponent
          let ext = sourceURL.pathExtension
          let targetURL = uniqueFileURL(in: directory, baseName: baseName, ext: ext)
          try fileManager.copyItem(at: sourceURL, to: targetURL)
          exportedURLs.append(targetURL)
        }
        continue
      }

      if let data = pngData(for: item) {
        let baseName = String(format: "Maccy_%@_%02d", stamp, index + 1)
        let targetURL = uniqueFileURL(in: directory, baseName: baseName, ext: "png")
        try data.write(to: targetURL, options: .atomic)
        exportedURLs.append(targetURL)
        continue
      }

      let text = plainText(for: item)
      if !text.isEmpty {
        let baseName = String(format: "Maccy_%@_%02d", stamp, index + 1)
        let targetURL = uniqueFileURL(in: directory, baseName: baseName, ext: "txt")
        try Data(text.utf8).write(to: targetURL, options: .atomic)
        exportedURLs.append(targetURL)
      }
    }

    return exportedURLs
  }

  static func cleanupExpiredTempFiles(in directory: URL, maxAge: TimeInterval = 3600) {
    let fileManager = FileManager.default
    guard let contents = try? fileManager.contentsOfDirectory(
      at: directory,
      includingPropertiesForKeys: [.contentModificationDateKey],
      options: [.skipsHiddenFiles]
    ) else {
      return
    }

    let cutoff = Date().addingTimeInterval(-maxAge)
    for fileURL in contents {
      let values = try? fileURL.resourceValues(forKeys: [.contentModificationDateKey])
      if let modifiedDate = values?.contentModificationDate, modifiedDate < cutoff {
        try? fileManager.removeItem(at: fileURL)
      }
    }
  }

  // MARK: - Execution

  func cancelSequentialPaste() {
    sequentialPasteTask?.cancel()
    sequentialPasteTask = nil
  }

  func paste(
    items decorators: [HistoryItemDecorator],
    flags modifierFlags: NSEvent.ModifierFlags = [],
    forceSequential: Bool = false
  ) {
    let items = decorators.map(\.item)
    guard !items.isEmpty else { return }

    cancelSequentialPaste()
    AppState.shared.popup.close()

    let removeFormatting = shouldRemoveFormatting(flags: modifierFlags)
    let shouldPaste = forceSequential || shouldTriggerPaste(flags: modifierFlags)
    let strategy: BatchPasteStrategy = forceSequential ? .sequentialPaste : Self.classify(items: items)

    switch strategy {
    case .imageFiles:
      Self.cleanupExpiredTempFiles(in: tempBatchDirectory)
      guard let fileURLs = try? Self.prepareImageFileURLs(for: items, in: tempBatchDirectory),
            !fileURLs.isEmpty else {
        runSequentialPaste(items: items, removeFormatting: removeFormatting)
        return
      }

      Clipboard.shared.copyFileURLsSilently(fileURLs)
      Notifier.notify(body: "已复制 \(fileURLs.count) 张图片", sound: .knock)

      if shouldPaste {
        sequentialPasteTask = Task { @MainActor in
          try? await Task.sleep(for: .milliseconds(80))
          guard !Task.isCancelled else { return }
          Clipboard.shared.paste()
        }
      }

    case .combinedText:
      let combined = Self.combineText(items: items)
      Clipboard.shared.copyStringSilently(combined)
      Notifier.notify(body: "已合并复制 \(items.count) 条文本", sound: .knock)

      if shouldPaste {
        sequentialPasteTask = Task { @MainActor in
          try? await Task.sleep(for: .milliseconds(60))
          guard !Task.isCancelled else { return }
          Clipboard.shared.paste()
        }
      }

    case .sequentialPaste:
      if shouldPaste {
        runSequentialPaste(items: items, removeFormatting: removeFormatting)
      } else {
        // Copy-only fallback when auto-paste is disabled: copy the first item.
        Clipboard.shared.copyItemSilently(items[0], removeFormatting: removeFormatting)
      }
    }
  }

  @discardableResult
  func exportToFolderInteractively(items decorators: [HistoryItemDecorator]) -> Bool {
    let items = decorators.map(\.item)
    guard !items.isEmpty else { return false }

    let panel = NSOpenPanel()
    panel.title = "保存选中项到文件夹"
    panel.message = "选择目标文件夹以批量导出 \(items.count) 条选中内容"
    panel.prompt = "导出"
    panel.canChooseFiles = false
    panel.canChooseDirectories = true
    panel.canCreateDirectories = true
    panel.allowsMultipleSelection = false

    NSApp.activate(ignoringOtherApps: true)
    let response = panel.runModal()
    guard response == .OK, let destinationURL = panel.url else {
      return false
    }

    let didStartAccess = destinationURL.startAccessingSecurityScopedResource()
    defer {
      if didStartAccess {
        destinationURL.stopAccessingSecurityScopedResource()
      }
    }

    do {
      let exported = try Self.export(items: items, to: destinationURL)
      Notifier.notify(
        body: "已保存 \(exported.count) 项到 \(destinationURL.lastPathComponent)",
        sound: .knock
      )
      return true
    } catch {
      Notifier.notify(body: "批量导出失败：\(error.localizedDescription)", sound: nil)
      return false
    }
  }

  private func runSequentialPaste(items: [HistoryItem], removeFormatting: Bool) {
    Accessibility.check()
    sequentialPasteTask = Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(120))
      for (index, item) in items.enumerated() {
        guard !Task.isCancelled else { return }
        Clipboard.shared.copyItemSilently(item, removeFormatting: removeFormatting)
        try? await Task.sleep(for: .milliseconds(40))
        guard !Task.isCancelled else { return }
        Clipboard.shared.paste()
        if index < items.count - 1 {
          try? await Task.sleep(for: .milliseconds(200))
        }
      }
      Notifier.notify(body: "已顺序粘贴 \(items.count) 项", sound: .knock)
    }
  }

  private func shouldTriggerPaste(flags modifierFlags: NSEvent.ModifierFlags) -> Bool {
    if modifierFlags.isEmpty {
      return Defaults[.pasteByDefault]
    }
    switch HistoryItemAction(modifierFlags) {
    case .copy:
      return false
    case .paste, .pasteWithoutFormatting:
      return true
    case .unknown:
      return Defaults[.pasteByDefault]
    }
  }

  private func shouldRemoveFormatting(flags modifierFlags: NSEvent.ModifierFlags) -> Bool {
    if modifierFlags.isEmpty {
      return Defaults[.removeFormattingByDefault]
    }
    return HistoryItemAction(modifierFlags) == .pasteWithoutFormatting
  }
}
