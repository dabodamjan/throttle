import Foundation

/// Which tool's detail the panel is showing, kept outside the view so the
/// selection survives the panel being closed and reopened.
final class SelectionModel: ObservableObject {
    @Published var selected: ToolUsage.Tool = .claude
}
