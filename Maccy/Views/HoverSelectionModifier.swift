import SwiftUI

private struct HoverSelectionModifier: ViewModifier {
  @Environment(AppState.self) private var appState
  var id: UUID

  func body(content: Content) -> some View {
    content.onHover { hovering in
      if hovering && !appState.navigator.isDragAndDropInProgress && !appState.isInlineEditingPreview {
        if appState.navigator.isMultiSelectInProgress {
          if !appState.navigator.isKeyboardNavigating {
            appState.navigator.hoverInMultiSelect(id: id)
          }
        } else if !appState.navigator.isKeyboardNavigating {
          appState.navigator.selectWithoutScrolling(id: id)
        } else {
          appState.navigator.hoverSelectionWhileKeyboardNavigating = id
        }
      }
    }
  }
}

extension View {
  func hoverSelectionId(_ id: UUID) -> some View {
    modifier(HoverSelectionModifier(id: id))
  }
}
