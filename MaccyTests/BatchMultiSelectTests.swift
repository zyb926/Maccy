import AppKit
import Foundation
import Testing
@testable import Maccy

extension SharedStateTests {
  @MainActor
  final class BatchMultiSelectTests {
    private let history = History.shared

    init() {
      history.clearAll()
    }

    private func makeTextItem(_ string: String) -> HistoryItem {
      let item = HistoryItem(contents: [
        HistoryItemContent(type: NSPasteboard.PasteboardType.string.rawValue, value: Data(string.utf8))
      ])
      item.title = string
      return item
    }

    private func makePNGData() -> Data {
      let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: 4,
        pixelsHigh: 4,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .calibratedRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
      )!
      return rep.representation(using: .png, properties: [:])!
    }

    private func makeTIFFData() -> Data {
      let image = NSImage(size: NSSize(width: 4, height: 4))
      image.lockFocus()
      NSColor.systemBlue.setFill()
      NSRect(x: 0, y: 0, width: 4, height: 4).fill()
      image.unlockFocus()
      return image.tiffRepresentation!
    }

    private func makeImageItem(tiff: Bool = false) -> HistoryItem {
      let type: NSPasteboard.PasteboardType = tiff ? .tiff : .png
      let data = tiff ? makeTIFFData() : makePNGData()
      return HistoryItem(contents: [
        HistoryItemContent(type: type.rawValue, value: data)
      ])
    }

    private func makeFileURLItem(_ url: URL) -> HistoryItem {
      return HistoryItem(contents: [
        HistoryItemContent(
          type: NSPasteboard.PasteboardType.fileURL.rawValue,
          value: url.dataRepresentation
        )
      ])
    }

    @Test("Non-contiguous toggle does not include default highlight and preserves selection while navigating")
    func nonContiguousSelectionAndKeyboardNavigation() {
      let item1 = history.add(makeTextItem("first"))
      let item2 = history.add(makeTextItem("second"))
      let item3 = history.add(makeTextItem("third"))
      let item4 = history.add(makeTextItem("fourth"))

      let navigator = NavigationManager(history: history, footer: Footer())
      navigator.select(item: item4) // top visible item highlighted by default

      // Toggling a non-default item enters multi-select with ONLY that item checked.
      navigator.toggleSelection(item: item2)
      #expect(navigator.isMultiSelectInProgress)
      #expect(navigator.selection.items == [item2])
      #expect(item2.selectionIndex == 0)
      #expect(!item4.isSelected)

      // Moving keyboard cursor must NOT wipe checked items.
      navigator.highlightNext()
      #expect(navigator.leadHistoryItem == item1)
      #expect(navigator.selection.items == [item2])

      // Toggling current focused item appends it as #2.
      navigator.toggleCurrentItemSelection()
      #expect(navigator.selection.items == [item2, item1])
      #expect(item2.selectionIndex == 0)
      #expect(item1.selectionIndex == 1)

      // Unchecking first item re-indexes remaining item to 0.
      navigator.toggleSelection(item: item2)
      #expect(navigator.selection.items == [item1])
      #expect(item1.selectionIndex == 0)
      #expect(!item2.isSelected)

      // Exiting multi-select restores normal single-selection behavior.
      navigator.exitMultiSelect()
      #expect(!navigator.isMultiSelectInProgress)
      #expect(navigator.selection.count == 1)
      #expect(item3.selectionIndex == -1)
    }

    @Test("Explicit multi-select toggle starts with zero checked items")
    func explicitMultiSelectMode() {
      let first = history.add(makeTextItem("alpha"))
      let second = history.add(makeTextItem("beta"))

      let navigator = NavigationManager(history: history, footer: Footer())
      navigator.select(item: second)

      navigator.toggleMultiSelectMode()
      #expect(navigator.isMultiSelectInProgress)
      #expect(navigator.selection.isEmpty)
      #expect(navigator.leadHistoryItem == second)

      navigator.toggleCurrentItemSelection()
      #expect(navigator.selection.items == [second])
      #expect(!first.isSelected)

      navigator.clearMultiSelection()
      #expect(navigator.isMultiSelectInProgress)
      #expect(navigator.selection.isEmpty)
    }

    @Test("Batch strategy classification covers images, text, and mixed items")
    func classifyStrategies() {
      let img1 = makeImageItem(tiff: false)
      let img2 = makeImageItem(tiff: true)
      let txt1 = makeTextItem("hello")
      let txt2 = makeTextItem("world")
      let imageFile = makeFileURLItem(URL(fileURLWithPath: "/tmp/sample.png"))
      let pdfFile = makeFileURLItem(URL(fileURLWithPath: "/tmp/doc.pdf"))

      #expect(BatchPasteManager.classify(items: [img1, img2]) == .imageFiles)
      #expect(BatchPasteManager.classify(items: [img1, imageFile]) == .imageFiles)
      #expect(BatchPasteManager.classify(items: [txt1, txt2]) == .combinedText)
      #expect(BatchPasteManager.combineText(items: [txt1, txt2]) == "hello\nworld")
      #expect(BatchPasteManager.classify(items: [img1, txt1]) == .sequentialPaste)
      #expect(BatchPasteManager.classify(items: [img1, pdfFile]) == .sequentialPaste)
    }

    @Test("Preparing image file URLs converts PNG and TIFF into ordered PNG files")
    func prepareImageFileURLs() throws {
      let tempDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("MaccyBatchTest_\(UUID().uuidString)", isDirectory: true)
      defer { try? FileManager.default.removeItem(at: tempDir) }

      let urls = try BatchPasteManager.prepareImageFileURLs(
        for: [makeImageItem(tiff: false), makeImageItem(tiff: true)],
        in: tempDir,
        timestamp: "20261216_200000"
      )

      #expect(urls.count == 2)
      #expect(urls[0].lastPathComponent == "Maccy_20261216_200000_01.png")
      #expect(urls[1].lastPathComponent == "Maccy_20261216_200000_02.png")
      #expect(FileManager.default.fileExists(atPath: urls[0].path))
      #expect(FileManager.default.fileExists(atPath: urls[1].path))
    }

    @Test("Export to folder saves images, text, and avoids filename collisions")
    func exportToFolder() throws {
      let tempDir = FileManager.default.temporaryDirectory
        .appendingPathComponent("MaccyExportTest_\(UUID().uuidString)", isDirectory: true)
      defer { try? FileManager.default.removeItem(at: tempDir) }

      let firstExport = try BatchPasteManager.export(
        items: [makeImageItem(tiff: false), makeTextItem("note content")],
        to: tempDir,
        timestamp: "20261216_200000"
      )
      #expect(firstExport.count == 2)
      #expect(firstExport[0].lastPathComponent == "Maccy_20261216_200000_01.png")
      #expect(firstExport[1].lastPathComponent == "Maccy_20261216_200000_02.txt")
      #expect(try String(contentsOf: firstExport[1], encoding: .utf8) == "note content")

      // Exporting again with same timestamp should auto-deduplicate filenames.
      let secondExport = try BatchPasteManager.export(
        items: [makeImageItem(tiff: false)],
        to: tempDir,
        timestamp: "20261216_200000"
      )
      #expect(secondExport.count == 1)
      #expect(secondExport[0].lastPathComponent == "Maccy_20261216_200000_01_2.png")
    }

    @Test("Inline preview text edit updates content, title, strips rich formats, and rejects empty text")
    func inlinePreviewTextEditing() {
      let richItem = HistoryItem(contents: [
        HistoryItemContent(
          type: NSPasteboard.PasteboardType.string.rawValue,
          value: Data("Lauren Tan (GitHub: poteto) 开发的 pstack".utf8)
        ),
        HistoryItemContent(
          type: NSPasteboard.PasteboardType.html.rawValue,
          value: Data("<p>Lauren Tan (GitHub: poteto) 开发的 pstack</p>".utf8)
        )
      ])
      richItem.title = richItem.generateTitle()
      let decorator = history.add(richItem)

      #expect(decorator.canEditTextInline)
      let updated = decorator.updatePlainTextContent("Lauren Tan 开发的 pstack")
      #expect(updated)
      #expect(decorator.item.text == "Lauren Tan 开发的 pstack")
      #expect(decorator.title == "Lauren Tan 开发的 pstack")
      #expect(decorator.previewText.string == "Lauren Tan 开发的 pstack")
      #expect(!decorator.hasRichText)

      // Empty or whitespace-only text must not wipe the record.
      let rejected = decorator.updatePlainTextContent("   \n  ")
      #expect(!rejected)
      #expect(decorator.item.text == "Lauren Tan 开发的 pstack")

      // Non-text items (images and files) must not allow inline text editing.
      let imageDecorator = HistoryItemDecorator(makeImageItem(tiff: false))
      #expect(!imageDecorator.canEditTextInline)
      #expect(!imageDecorator.updatePlainTextContent("should fail"))

      let fileDecorator = HistoryItemDecorator(makeFileURLItem(URL(fileURLWithPath: "/tmp/a.png")))
      #expect(!fileDecorator.canEditTextInline)
    }
  }
}
