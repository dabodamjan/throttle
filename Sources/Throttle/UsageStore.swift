import Foundation
import Combine

final class UsageStore: ObservableObject {
    @Published private(set) var items: [ToolUsage] = []
    @Published private(set) var lastUpdated: Date? = nil

    @Published var notificationsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(notificationsEnabled, forKey: Keys.notificationsEnabled)
            if notificationsEnabled { UsageNotifier.requestAuthorizationIfNeeded() }
        }
    }
    @Published var launchAtLogin: Bool {
        didSet { LaunchAtLogin.setEnabled(launchAtLogin) }
    }

    private enum Keys {
        static let notificationsEnabled = "throttle.notificationsEnabled"
    }

    private var timer: Timer?
    private var refreshInFlight = false
    private let refreshLock = NSLock()

    init() {
        let defaults = UserDefaults.standard
        self.notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
        self.launchAtLogin = LaunchAtLogin.isEnabled
        if notificationsEnabled { UsageNotifier.requestAuthorizationIfNeeded() }
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }

    func refresh() {
        // Fetches are sequential and can take a while when everything times
        // out, so never stack a second sweep on top of a running one.
        refreshLock.lock()
        let alreadyRunning = refreshInFlight
        if !alreadyRunning { refreshInFlight = true }
        refreshLock.unlock()
        guard !alreadyRunning else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            self?.computeAndPublish()
            self?.refreshLock.lock()
            self?.refreshInFlight = false
            self?.refreshLock.unlock()
        }
    }

    /// The Claude accounts shown, in display order. The primary account uses
    /// the credentials Claude Code stored itself (Keychain / credentials
    /// file); the extra accounts each read a bare OAuth token from the
    /// environment or ~/.config/dabo/secrets.env (see SecretsEnv). Raw tokens
    /// carry no plan metadata, so extra accounts get a fixed plan label.
    private struct ClaudeAccount {
        let tool: ToolUsage.Tool
        let tokenVariable: String?
        let planLabel: String?
    }

    private static let claudeAccounts: [ClaudeAccount] = [
        ClaudeAccount(tool: .claude, tokenVariable: nil, planLabel: nil),
        ClaudeAccount(tool: .claudeB, tokenVariable: "CLAUDE_DELEGATE_OAUTH_TOKEN", planLabel: "Max 20x"),
        ClaudeAccount(tool: .claudeC, tokenVariable: "CLAUDE_C_OAUTH_TOKEN", planLabel: "Max 20x"),
    ]

    /// Gap between account fetches: three concurrent requests from one IP
    /// trip the usage endpoint's burst limit (HTTP 429), so the accounts are
    /// fetched one after another with a small pause instead.
    private static let interAccountGap: TimeInterval = 0.4

    private func computeAndPublish() {
        var result: [ToolUsage] = []

        for (index, account) in Self.claudeAccounts.enumerated() {
            if index > 0 { Thread.sleep(forTimeInterval: Self.interAccountGap) }
            result.append(Self.claudeRow(for: account))
        }

        if let snap = CodexUsageEngine.computeSnapshot() {
            let note = snap.planType.map { "Plan: \($0) — live from OpenAI API" }
                ?? (snap.secondaryPercent == nil ? "Weekly window not exposed for your plan by OpenAI's API" : nil)
            result.append(ToolUsage(
                tool: .codex,
                sessionPercent: snap.primaryPercent,
                sessionResetsLabel: snap.primaryResetsLabel,
                weeklyPercent: snap.secondaryPercent,
                weeklyResetsLabel: snap.secondaryResetsLabel,
                available: true,
                note: note
            ))
        } else {
            result.append(ToolUsage(tool: .codex, sessionPercent: nil, sessionResetsLabel: nil, weeklyPercent: nil, weeklyResetsLabel: nil, available: false, note: "No local Codex CLI sessions found"))
        }

        let notificationsEnabled = self.notificationsEnabled
        DispatchQueue.main.async {
            self.items = result
            self.lastUpdated = Date()
            UsageNotifier.checkThresholds(items: result, enabled: notificationsEnabled)
        }
    }

    /// A Claude account's percent is ONLY ever the live number from
    /// Anthropic's usage API. When the fetch fails (rate limit, network,
    /// missing token) the row is plainly unavailable — never an estimate
    /// dressed up as a percent.
    private static func claudeRow(for account: ClaudeAccount) -> ToolUsage {
        let outcome: ClaudeOAuthEngine.Outcome
        if let tokenVariable = account.tokenVariable {
            if let token = SecretsEnv.value(for: tokenVariable) {
                outcome = ClaudeOAuthEngine.fetch(accessToken: token, planLabel: account.planLabel)
            } else {
                return ToolUsage(
                    tool: account.tool,
                    sessionPercent: nil, sessionResetsLabel: nil,
                    weeklyPercent: nil, weeklyResetsLabel: nil,
                    available: false,
                    note: "No token found — set \(tokenVariable) in ~/.config/dabo/secrets.env",
                    configured: false
                )
            }
        } else {
            outcome = ClaudeOAuthEngine.fetchPrimary()
        }

        switch outcome {
        case .success(let snap):
            return ToolUsage(
                tool: account.tool,
                sessionPercent: snap.sessionPercent,
                sessionResetsLabel: snap.sessionResetsLabel,
                weeklyPercent: snap.weeklyPercent,
                weeklyResetsLabel: snap.weeklyResetsLabel,
                available: true,
                note: snap.planLabel.map { "Plan: \($0) — live from Anthropic" } ?? "Live from Anthropic"
            )
        case .rateLimited:
            return unavailableRow(for: account.tool, note: "Rate limited by Anthropic right now — numbers refresh on the next poll")
        case .noCredentials:
            return unavailableRow(for: account.tool, note: "Sign in with `claude login` to see live usage")
        case .unavailable:
            return unavailableRow(for: account.tool, note: "Couldn't fetch live usage from Anthropic — token may be expired or the network is down")
        }
    }

    private static func unavailableRow(for tool: ToolUsage.Tool, note: String) -> ToolUsage {
        ToolUsage(
            tool: tool,
            sessionPercent: nil, sessionResetsLabel: nil,
            weeklyPercent: nil, weeklyResetsLabel: nil,
            available: false,
            note: note
        )
    }
}
