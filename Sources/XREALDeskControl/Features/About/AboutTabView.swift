import SwiftUI

/// About / legal / safety summary tab.
struct AboutTabView: View {
    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "0.1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    Image(systemName: "eyeglasses")
                        .font(.system(size: 40))
                        .foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("XREAL DeskControl")
                            .font(.title2.bold())
                        Text("Version \(version)")
                            .foregroundStyle(.secondary)
                    }
                }

                SectionCard("Safety", systemImage: "checkmark.shield") {
                    VStack(alignment: .leading, spacing: 6) {
                        bullet("Starts in read-only mode every launch — no changes are sent to the glasses until you opt in.")
                        bullet("No firmware flashing and no hidden writes.")
                        bullet("Experimental commands always ask for confirmation first.")
                        bullet("Unsupported models are clearly flagged and their controls disabled.")
                    }
                }

                CalloutBanner(
                    kind: .info,
                    message: "XREAL's on-device control protocol is not publicly documented. v1 ships as a complete, safe control surface: it tracks and saves your desired settings and profiles, but does not write them to the hardware. See docs/PROTOCOL.md."
                )

                Text("XREAL DeskControl is an independent, third-party utility. It is not affiliated with, authorized, or endorsed by XREAL. “XREAL”, “One”, and “Air” are trademarks of their respective owner.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "circle.fill").font(.system(size: 5)).padding(.top, 6)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

#if DEBUG
#Preview {
    AboutTabView().withAppEnvironment(.preview()).frame(width: 600, height: 500)
}
#endif
