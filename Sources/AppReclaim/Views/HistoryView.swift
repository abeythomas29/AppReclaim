import SwiftUI

struct HistoryView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeaderView(
                    eyebrow: "History",
                    title: "Recent cleanup activity",
                    description: "Every cleanup action is logged here so users can understand what AppReclaim moved to Trash and how much space it recovered."
                )

                if appState.history.isEmpty {
                    ContentUnavailableView("No Cleanup History Yet", systemImage: "clock.badge.xmark", description: Text("Trash actions will appear here with reclaimed space and item counts."))
                } else {
                    ForEach(appState.history) { record in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(record.title)
                                    .font(.headline)
                                Spacer()
                                Text(record.bytesRecovered.humanReadableSize)
                                    .font(.headline)
                            }
                            Text(record.timestamp.formatted(date: .abbreviated, time: .shortened))
                                .foregroundStyle(.secondary)
                            Text("\(record.itemCount) items moved to Trash")
                                .font(.subheadline)
                            ForEach(record.details.prefix(5), id: \.self) { detail in
                                Text(detail)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textSelection(.enabled)
                            }
                        }
                        .padding(16)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                    }
                }
            }
            .padding(24)
        }
    }
}
