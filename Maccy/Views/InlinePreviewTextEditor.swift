import AppKit
import SwiftUI

final class InlineEditableTextView: NSTextView {
  var onFocusChange: ((Bool) -> Void)?
  var onPartialCopy: (() -> Void)?
  var onCommitAndPaste: (() -> Void)?
  var onExitEditing: (() -> Void)?

  private let inlineUndoManager = UndoManager()

  override var mouseDownCanMoveWindow: Bool {
    false
  }

  override var undoManager: UndoManager? {
    inlineUndoManager
  }

  func resetUndoHistory() {
    inlineUndoManager.removeAllActions()
  }

  override func becomeFirstResponder() -> Bool {
    let result = super.becomeFirstResponder()
    if result {
      onFocusChange?(true)
    }
    return result
  }

  override func resignFirstResponder() -> Bool {
    let result = super.resignFirstResponder()
    if result {
      onFocusChange?(false)
    }
    return result
  }

  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    guard window?.firstResponder === self else {
      return super.performKeyEquivalent(with: event)
    }
    guard event.type == .keyDown else {
      return super.performKeyEquivalent(with: event)
    }

    let flags = event.modifierFlags
      .intersection(.deviceIndependentFlagsMask)
      .subtracting([.capsLock, .numericPad, .function])

    // ⌘ + Return / Keypad Enter: save and immediately paste the edited item.
    if flags == [.command], event.keyCode == 36 || event.keyCode == 76 {
      onCommitAndPaste?()
      return true
    }

    guard let chars = event.charactersIgnoringModifiers?.lowercased() else {
      return super.performKeyEquivalent(with: event)
    }

    if flags == [.command] {
      switch chars {
      case "c":
        if selectedRange().length > 0 {
          copy(nil)
          onPartialCopy?()
        } else {
          selectAll(nil)
          copy(nil)
          onPartialCopy?()
        }
        return true
      case "x":
        cut(nil)
        return true
      case "v":
        paste(nil)
        return true
      case "a":
        selectAll(nil)
        return true
      case "z":
        if inlineUndoManager.canUndo {
          inlineUndoManager.undo()
        }
        return true
      default:
        break
      }
    } else if flags == [.command, .shift], chars == "z" {
      if inlineUndoManager.canRedo {
        inlineUndoManager.redo()
      }
      return true
    }

    return super.performKeyEquivalent(with: event)
  }

  override func cancelOperation(_ sender: Any?) {
    guard !hasMarkedText() else { return }
    onExitEditing?()
  }
}

struct InlinePreviewTextEditor: NSViewRepresentable {
  let itemID: UUID
  let text: String
  var onFocusChange: (Bool) -> Void
  var onTextChange: (String) -> Void
  var onPartialCopy: () -> Void
  var onCommitAndPaste: () -> Void
  var onExitEditing: () -> Void

  func makeCoordinator() -> Coordinator {
    Coordinator(self)
  }

  func makeNSView(context: Context) -> NSScrollView {
    let textView = InlineEditableTextView(usingTextLayoutManager: true)
    textView.isEditable = true
    textView.isSelectable = true
    textView.allowsUndo = true
    textView.isRichText = false
    textView.importsGraphics = false
    textView.isAutomaticQuoteSubstitutionEnabled = false
    textView.isAutomaticDashSubstitutionEnabled = false
    textView.isAutomaticSpellingCorrectionEnabled = false
    textView.drawsBackground = false
    textView.font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
    textView.textColor = .labelColor
    textView.insertionPointColor = .controlAccentColor
    textView.textContainerInset = NSSize(width: 4, height: 4)
    textView.minSize = .zero
    textView.maxSize = NSSize(
      width: CGFloat.greatestFiniteMagnitude,
      height: CGFloat.greatestFiniteMagnitude
    )
    textView.isVerticallyResizable = true
    textView.isHorizontallyResizable = false
    textView.autoresizingMask = [.width]
    textView.textContainer?.lineFragmentPadding = 2
    textView.textContainer?.widthTracksTextView = true
    textView.textContainer?.heightTracksTextView = false
    textView.string = text
    textView.delegate = context.coordinator

    bindCallbacks(to: textView, coordinator: context.coordinator)

    let scrollView = NSScrollView()
    scrollView.documentView = textView
    scrollView.hasVerticalScroller = true
    scrollView.hasHorizontalScroller = false
    scrollView.autohidesScrollers = true
    scrollView.borderType = .noBorder
    scrollView.drawsBackground = false
    context.coordinator.currentItemID = itemID
    return scrollView
  }

  func updateNSView(_ scrollView: NSScrollView, context: Context) {
    context.coordinator.parent = self
    guard let textView = scrollView.documentView as? InlineEditableTextView else { return }

    bindCallbacks(to: textView, coordinator: context.coordinator)

    let isFirstResponder = textView.window?.firstResponder === textView
    if context.coordinator.currentItemID != itemID {
      context.coordinator.currentItemID = itemID
      context.coordinator.isProgrammaticUpdate = true
      textView.string = text
      textView.resetUndoHistory()
      context.coordinator.isProgrammaticUpdate = false
    } else if !isFirstResponder && textView.string != text {
      context.coordinator.isProgrammaticUpdate = true
      textView.string = text
      context.coordinator.isProgrammaticUpdate = false
    }
  }

  static func dismantleNSView(_ scrollView: NSScrollView, coordinator: Coordinator) {
    if let textView = scrollView.documentView as? InlineEditableTextView {
      textView.delegate = nil
      textView.onFocusChange = nil
      textView.onPartialCopy = nil
      textView.onCommitAndPaste = nil
      textView.onExitEditing = nil
    }
  }

  private func bindCallbacks(to textView: InlineEditableTextView, coordinator: Coordinator) {
    textView.onFocusChange = { [weak textView] focused in
      coordinator.parent.onFocusChange(focused)
      if !focused, let textView {
        // Restore last valid non-empty text if user leaves editor blank.
        if textView.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
          coordinator.isProgrammaticUpdate = true
          textView.string = coordinator.parent.text
          coordinator.isProgrammaticUpdate = false
        }
      }
    }
    textView.onPartialCopy = {
      coordinator.parent.onPartialCopy()
    }
    textView.onCommitAndPaste = {
      coordinator.parent.onCommitAndPaste()
    }
    textView.onExitEditing = { [weak textView] in
      textView?.window?.makeFirstResponder(nil)
      coordinator.parent.onExitEditing()
    }
  }

  final class Coordinator: NSObject, NSTextViewDelegate {
    var parent: InlinePreviewTextEditor
    var currentItemID: UUID?
    var isProgrammaticUpdate = false

    init(_ parent: InlinePreviewTextEditor) {
      self.parent = parent
    }

    func textDidChange(_ notification: Notification) {
      guard !isProgrammaticUpdate,
            let textView = notification.object as? NSTextView,
            !textView.hasMarkedText() else {
        return
      }
      parent.onTextChange(textView.string)
    }

    func textDidEndEditing(_ notification: Notification) {
      guard !isProgrammaticUpdate,
            let textView = notification.object as? NSTextView else {
        return
      }
      let current = textView.string
      if !current.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        parent.onTextChange(current)
      }
    }
  }
}
