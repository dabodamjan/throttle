import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: UsageStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Launch at login", isOn: $store.launchAtLogin)
                Toggle("Notify at 90% used", isOn: $store.notificationsEnabled)
            }
            .toggleStyle(.switch)
            .tint(.green)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.white)

            Text("Usage numbers are always live from each provider's own API. When a fetch fails, the account shows as unavailable until the next poll — never an estimate.")
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.5)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.07)))
    }
}
