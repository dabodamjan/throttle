import SwiftUI

struct BarRow: View {
    let title: String
    let percent: Double?
    let resetsLabel: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)
                Spacer()
                if let resetsLabel {
                    Text("Resets \(resetsLabel)")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.10))
                    if let percent {
                        Capsule()
                            .fill(StatusColor.forPercent(percent))
                            .frame(width: max(4, geo.size.width * min(1.0, percent)))
                    }
                }
            }
            .frame(height: 5)
            Text(usedLabel)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
        }
    }

    private var usedLabel: String {
        guard let percent else { return "Not available" }
        return "\(Int(percent * 100))% used"
    }
}
