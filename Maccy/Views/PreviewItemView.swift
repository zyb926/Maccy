import AppKit
import KeyboardShortcuts
import SwiftUI

struct PreviewItemView: View {
  private static let largeTextThreshold = 1_000

  @Environment(AppState.self) private var appState
  var item: HistoryItemDecorator

  @State private var isHoveringText = false
  @State private var isEditingInline = false
  @State private var isEmptyWarning = false
  @State private var showCopiedToast = false
  @State private var copiedToastTask: Task<Void, Never>?

  @ViewBuilder
  func previewImage(content: () -> some View) -> some View {
    content()
      .aspectRatio(contentMode: .fit)
      .clipShape(.rect(cornerRadius: 5))
  }

  private func triggerCopiedToast() {
    copiedToastTask?.cancel()
    showCopiedToast = true
    copiedToastTask = Task { @MainActor in
      try? await Task.sleep(for: .milliseconds(1500))
      guard !Task.isCancelled else { return }
      showCopiedToast = false
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if item.hasImage {
        AsyncView<NSImage?, _, _>(id: item.id) {
          return await item.asyncGetPreviewImage()
        } content: { image in
          if let image = image {
            previewImage {
              Image(nsImage: image)
                .resizable()
            }
          } else {
            previewImage {
              ZStack {
                Color.gray.opacity(0.3)
                  .frame(
                    idealWidth: HistoryItemDecorator.previewImageSize.width,
                    idealHeight: HistoryItemDecorator.previewImageSize.height
                  )
                Image(systemName: "photo.badge.exclamationmark")
                  .symbolRenderingMode(.multicolor)
                  .frame(alignment: .center)
              }
            }
          }
        } placeholder: {
          previewImage {
            ZStack {
              Color.gray.opacity(0.3)
                .frame(
                  idealWidth: HistoryItemDecorator.previewImageSize.width,
                  idealHeight: HistoryItemDecorator.previewImageSize.height
                )
              ProgressView()
                .frame(alignment: .center)
            }
          }
        }
      } else if item.canEditTextInline {
        VStack(alignment: .leading, spacing: 6) {
          InlinePreviewTextEditor(
            itemID: item.id,
            text: item.previewText.string,
            onFocusChange: { focused in
              isEditingInline = focused
              appState.isInlineEditingPreview = focused
              if !focused {
                isEmptyWarning = false
              }
            },
            onTextChange: { newText in
              if newText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                isEmptyWarning = true
              } else {
                isEmptyWarning = false
                item.updatePlainTextContent(newText)
              }
            },
            onPartialCopy: {
              triggerCopiedToast()
            },
            onCommitAndPaste: {
              appState.pasteEditedItem(item)
            },
            onExitEditing: {
              isEditingInline = false
              appState.isInlineEditingPreview = false
              isEmptyWarning = false
            }
          )
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
              .fill(
                isEditingInline
                  ? Color(nsColor: .textBackgroundColor).opacity(0.55)
                  : (isHoveringText ? Color.secondary.opacity(0.08) : Color.clear)
              )
          )
          .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
              .stroke(
                isEmptyWarning
                  ? Color.orange.opacity(0.85)
                  : (isEditingInline
                    ? Color.accentColor.opacity(0.75)
                    : (isHoveringText ? Color.secondary.opacity(0.35) : Color.clear)),
                lineWidth: 1
              )
          )
          .onHover { hovering in
            isHoveringText = hovering
          }
          .excludeFromWindowMovableByBackground()

          HStack(spacing: 6) {
            if showCopiedToast {
              Label("已复制选中内容，可直接 ⌘V", systemImage: "checkmark.circle.fill")
                .font(.caption2)
                .foregroundStyle(.green)
            } else if isEmptyWarning {
              Label("内容为空，退出将恢复原文", systemImage: "exclamationmark.triangle.fill")
                .font(.caption2)
                .foregroundStyle(.orange)
            } else if isEditingInline {
              Text("已自动保存 · Esc 退出")
                .font(.caption2)
                .foregroundStyle(.secondary)
            } else if isHoveringText {
              Text("点击直接编辑，划选 ⌘C 局部复制")
                .font(.caption2)
                .foregroundStyle(.secondary)
            } else {
              Text(" ")
                .font(.caption2)
            }

            Spacer(minLength: 4)

            if isEditingInline {
              Button {
                appState.pasteEditedItem(item)
              } label: {
                Text("粘贴 ⌘⏎")
                  .font(.caption2.weight(.medium))
                  .padding(.horizontal, 6)
                  .padding(.vertical, 2)
                  .background(
                    Color.accentColor,
                    in: RoundedRectangle(cornerRadius: 4, style: .continuous)
                  )
                  .foregroundStyle(.white)
              }
              .buttonStyle(.plain)
              .disabled(isEmptyWarning)
              .help("保存并立即粘贴修改后的内容 (⌘⏎)")
            }
          }
          .padding(.horizontal, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: item.id) {
          isEmptyWarning = false
          showCopiedToast = false
        }
      } else {
        if item.previewText.byteCount >= Self.largeTextThreshold {
          LargeTextView(text: item.previewText.string)
            .id("textpreview-\(item.id)")
        } else {
          ScrollView {
            Text(item.previewText.string)
              .font(.body)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
          .frame(maxWidth: .infinity)
        }
      }

      Spacer(minLength: 0)

      Divider()
        .padding(.bottom)

      if let application = item.application {
        HStack(spacing: 3) {
          Text("Application", tableName: "PreviewItemView")
          AppImageView(
            appImage: item.applicationImage,
            size: NSSize(width: 11, height: 11)
          )
          Text(application)
        }
      }

      if item.hasImage, let image = item.item.image {
        HStack(spacing: 3) {
          Text("Dimensions", tableName: "PreviewItemView")
          Text("\(Int(image.pixelSize.width))×\(Int(image.pixelSize.height))")
        }
      }

      if item.hasImage, let size = item.imageSize {
        HStack(spacing: 3) {
          Text("Size", tableName: "PreviewItemView")
          Text(size)
        }
      }

      HStack(spacing: 3) {
        Text("FirstCopyTime", tableName: "PreviewItemView")
        Text(item.item.firstCopiedAt, style: .date)
        Text(item.item.firstCopiedAt, style: .time)
      }

      HStack(spacing: 3) {
        Text("LastCopyTime", tableName: "PreviewItemView")
        Text(item.item.lastCopiedAt, style: .date)
        Text(item.item.lastCopiedAt, style: .time)
      }

      HStack(spacing: 3) {
        Text("NumberOfCopies", tableName: "PreviewItemView")
        Text(String(item.item.numberOfCopies))
      }
    }
    .controlSize(.small)
  }
}
