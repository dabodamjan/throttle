import Foundation

struct ToolUsage: Identifiable {
    enum Tool: String, CaseIterable {
        case claude = "Claude"
        case claudeB = "Fable B"
        case claudeC = "Fable C"
        case codex = "Codex"

        /// All three Anthropic accounts share the Claude brand mark and the
        /// live-usage engine; only their tokens differ.
        var isClaudeAccount: Bool {
            switch self {
            case .claude, .claudeB, .claudeC: return true
            case .codex: return false
            }
        }
    }

    var id: String { tool.rawValue }
    let tool: Tool
    /// 0...1, nil when unavailable
    let sessionPercent: Double?
    let sessionResetsLabel: String?
    let weeklyPercent: Double?
    let weeklyResetsLabel: String?
    let available: Bool
    let note: String?
    /// False only for an extra Claude account with no token set up at all —
    /// those are skipped in the menu bar, while a configured account whose
    /// live fetch failed still shows there as a dash.
    var configured: Bool = true
}
