import AppKit
import SwiftUI
import TrendingKit

struct ContentView: View {
    @State private var model = TrendingModel()

    var body: some View {
        VStack(spacing: 0) {
            content
            Divider()
            footer
        }
        .frame(minWidth: 480, minHeight: 420)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Period", selection: $model.period) {
                    ForEach(TrendingPeriod.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await model.refresh() }
                } label: {
                    if model.isLoading { ProgressView().controlSize(.small) } else { Image(systemName: "arrow.clockwise") }
                }
                .help("Refresh")
                .keyboardShortcut("r")
            }
        }
        .task(id: model.period) { await model.refresh() }
    }

    @ViewBuilder
    private var content: some View {
        if let snapshot = model.load?.snapshot {
            List {
                ForEach(Array(snapshot.repos.enumerated()), id: \.element.id) { index, repo in
                    RepoListRow(rank: index + 1, repo: repo)
                }
            }
            .listStyle(.inset)
        } else if model.load?.isFailure == true {
            ContentUnavailableView {
                Label("Can't reach GitHub", systemImage: "wifi.slash")
            } description: {
                Text("Check your connection and press Refresh. The widget keeps trying on its own.")
            }
        } else {
            ProgressView("Loading trending repositories...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(status)
                .font(.caption)
                .foregroundStyle(.secondary)
            Label("To add the widget: right-click the desktop, choose Edit Widgets, then search for GitHub Trending.",
                  systemImage: "square.grid.2x2")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    private var status: String {
        guard let load = model.load, let snapshot = load.snapshot else { return " " }
        let ago = RelativeDateTimeFormatter().localizedString(for: snapshot.fetchedAt, relativeTo: Date())
        var text = load.isStale ? "Offline, showing saved data from \(ago)." : "Updated \(ago)."
        if snapshot.source == .searchAPI {
            text += " GitHub's trending page was unavailable, so this is new repositories ranked by stars."
        }
        return text
    }
}

struct RepoListRow: View {
    let rank: Int
    let repo: TrendingRepo

    var body: some View {
        Button {
            NSWorkspace.shared.open(repo.url)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Text("\(rank)")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .frame(width: 28, alignment: .trailing)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(repo.name).font(.headline)
                        Text(repo.owner).foregroundStyle(.secondary)
                    }
                    if let summary = repo.summary {
                        Text(summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if let language = repo.language {
                        HStack(spacing: 5) {
                            Circle().fill(Color(hexString: repo.languageColorHex) ?? .secondary).frame(width: 8, height: 8)
                            Text(language).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    if let gained = repo.starsGained {
                        Text(Formatting.gain(gained)).font(.headline.monospacedDigit()).foregroundStyle(.green)
                    }
                    Text("★ " + Formatting.compact(repo.stars)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Open on GitHub") { NSWorkspace.shared.open(repo.url) }
            Button("Copy Link") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(repo.url.absoluteString, forType: .string)
            }
        }
    }
}

extension Color {
    init?(hexString: String?) {
        guard var s = hexString, s.hasPrefix("#") else { return nil }
        s.removeFirst()
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}
