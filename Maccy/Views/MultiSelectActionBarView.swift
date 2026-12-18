import SwiftUI

struct MultiSelectActionBarView: View {
  @Environment(AppState.self) private var appState

  private var selectedCount: Int {
    appState.navigator.selection.count
  }

  private var hasSelection: Bool {
    selectedCount > 0
  }

  private var strategyHint: String {
    guard hasSelection else { return "空格/点击勾选，↑↓ 移动光标" }
    switch BatchPasteManager.classify(items: appState.navigator.selection.items.map(\.item)) {
    case .imageFiles:
      return "多图文件一次粘贴"
    case .combinedText:
      return "换行合并粘贴"
    case .sequentialPaste:
      return "按序号逐条粘贴"
    }
  }

  var body: some View {
    VStack(spacing: 5) {
      Divider()
        .padding(.horizontal, Popup.horizontalSeparatorPadding)

      HStack(spacing: 6) {
        Text("已选 \(selectedCount) 项")
          .font(.caption.weight(.semibold))
          .monospacedDigit()
          .foregroundStyle(.primary)

        Text(strategyHint)
          .font(.caption2)
          .foregroundStyle(.secondary)
          .lineLimit(1)
          .truncationMode(.tail)

        Spacer(minLength: 4)

        if hasSelection {
          Button("清空") {
            appState.navigator.clearMultiSelection()
          }
          .buttonStyle(.plain)
          .font(.caption)
          .foregroundStyle(.secondary)
        }

        Button("退出") {
          appState.navigator.exitMultiSelect()
        }
        .buttonStyle(.plain)
        .font(.caption)
        .foregroundStyle(.secondary)
        .help("退出多选模式 (Esc)")
      }
      .padding(.horizontal, 8)

      HStack(spacing: 6) {
        Button {
          appState.batchPasteSelection(forceSequential: false)
        } label: {
          Label("统一粘贴 ⏎", systemImage: "doc.on.clipboard")
            .font(.caption.weight(.medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .padding(.horizontal, 6)
            .background(
              hasSelection ? Color.accentColor : Color.secondary.opacity(0.2),
              in: RoundedRectangle(cornerRadius: Popup.cornerRadius, style: .continuous)
            )
            .foregroundStyle(hasSelection ? Color.white : .secondary)
        }
        .buttonStyle(.plain)
        .disabled(!hasSelection)
        .help("按所选类型智能统一粘贴 (⏎)")

        Button {
          appState.batchPasteSelection(forceSequential: true)
        } label: {
          Label("逐条 ⌥⏎", systemImage: "list.number")
            .font(.caption)
            .padding(.vertical, 4)
            .padding(.horizontal, 7)
            .background(
              Color.secondary.opacity(hasSelection ? 0.16 : 0.08),
              in: RoundedRectangle(cornerRadius: Popup.cornerRadius, style: .continuous)
            )
            .foregroundStyle(hasSelection ? .primary : .secondary)
        }
        .buttonStyle(.plain)
        .disabled(!hasSelection)
        .help("按勾选顺序逐条自动 ⌘V 粘贴 (⌥⏎)")

        Button {
          appState.exportSelectionToFolder()
        } label: {
          Label("存文件夹", systemImage: "folder.badge.plus")
            .font(.caption)
            .padding(.vertical, 4)
            .padding(.horizontal, 7)
            .background(
              Color.secondary.opacity(hasSelection ? 0.16 : 0.08),
              in: RoundedRectangle(cornerRadius: Popup.cornerRadius, style: .continuous)
            )
            .foregroundStyle(hasSelection ? .primary : .secondary)
        }
        .buttonStyle(.plain)
        .disabled(!hasSelection)
        .help("将选中内容批量保存到文件夹 (⌘⇧S)")
      }
      .padding(.horizontal, 8)
    }
    .padding(.vertical, 5)
    .excludeFromWindowMovableByBackground()
  }
}
