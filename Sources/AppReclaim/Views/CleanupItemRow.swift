import AppKit
import SwiftUI

struct CleanupItemRow: View {
    let item: CleanupItem
    let isSelected: Bool
    let toggle: (Bool) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Toggle("", isOn: Binding(
                get: { isSelected },
                set: toggle
            ))
            .labelsHidden()

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(item.url.lastPathComponent)
                        .font(.headline)
                    Spacer()
                    if item.sizeInBytes > 0 {
                        Text(item.sizeInBytes.humanReadableSize)
                            .font(.headline)
                    } else {
                        Text("Calculating...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 8) {
                    riskBadge(item.risk)
                    kindBadge(item.kind.rawValue)
                    if let appName = item.appName {
                        kindBadge(appName)
                    }
                }

                Text(item.reason)
                    .foregroundStyle(.secondary)

                Text(item.url.path)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .textSelection(.enabled)

                HStack {
                    if let modified = item.lastModified {
                        Text("Modified \(modified.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Reveal in Finder") {
                        NSWorkspace.shared.activateFileViewerSelecting([item.url])
                    }
                    .buttonStyle(.link)
                }
            }
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private func riskBadge(_ risk: CleanupRisk) -> some View {
        Text(risk.rawValue)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color(for: risk).opacity(0.15), in: Capsule())
            .foregroundStyle(color(for: risk))
    }

    private func kindBadge(_ value: String) -> some View {
        Text(value)
            .font(.caption)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.secondary.opacity(0.12), in: Capsule())
    }

    private func color(for risk: CleanupRisk) -> Color {
        switch risk {
        case .safe:
            return .green
        case .review:
            return .orange
        case .dangerous:
            return .red
        }
    }
}
