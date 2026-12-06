import SwiftUI

struct SportsView: View {
    @EnvironmentObject var sports: SportsStore
    @State private var selection: SportsSelection
    @State private var mode: SportsMode = .scores

    init(initial: SportsSelection) {
        _selection = State(initialValue: initial)
    }

    private var loadKey: String {
        "\(selection)-\(mode.rawValue)"
    }

    var body: some View {
        VStack(spacing: 0) {
            chips
            content
        }
        .navigationTitle("Sports")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: loadKey) { await load() }
        .onChange(of: selection) { _, new in
            if case .league(let league) = new, league.isCricket, mode == .table {
                mode = .scores
            }
        }
    }

    // MARK: Chips

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SportsLeague.allCases) { league in
                    chip(league.label, icon: league.icon, selected: selection == .league(league)) {
                        selection = .league(league)
                    }
                }
                chip("Favorites (\(sports.favorites.count))", icon: "star", selected: selection == .favorites) {
                    selection = .favorites
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
    }

    private func chip(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.subheadline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        switch selection {
        case .favorites:
            FavoritesView()
        case .league(let league):
            leagueContent(league)
        }
    }

    private func modes(for league: SportsLeague) -> [SportsMode] {
        league.hasTable ? SportsMode.allCases : [.scores, .upcoming]
    }

    private func leagueContent(_ league: SportsLeague) -> some View {
        VStack(spacing: 8) {
            Picker("View", selection: $mode) {
                ForEach(modes(for: league)) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if mode == .table && league.hasTable {
                table(league)
            } else {
                matchList(league, mode == .upcoming ? .upcoming : .scores)
            }
        }
    }

    private func matchList(_ league: SportsLeague, _ listMode: SportsMode) -> some View {
        let key = SportsStore.key(league, listMode)
        let items = sports.list(league, listMode)
        return List {
            if items.isEmpty {
                Section {
                    emptyState(key: key, empty: listMode == .upcoming ? "No upcoming matches found." : "No matches right now.")
                }
            } else {
                ForEach(grouped(items), id: \.0) { group in
                    Section(group.0) {
                        ForEach(group.1) { match in
                            MatchRow(match: match)
                        }
                    }
                }
                Section {
                    Text(footer(key))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable { await sports.refresh(league, mode: listMode, force: true) }
    }

    private func table(_ league: SportsLeague) -> some View {
        let key = SportsStore.key(league, .table)
        let rows = sports.standings[key] ?? []
        return List {
            if rows.isEmpty {
                Section {
                    emptyState(key: key, empty: "No table available.")
                }
            } else {
                Section {
                    tableHeader
                    ForEach(rows) { row in
                        standingRow(row)
                            .swipeActions {
                                Button {
                                    sports.toggleFavorite(row.team)
                                } label: {
                                    Label("Favorite", systemImage: "star")
                                }
                                .tint(.yellow)
                            }
                    }
                } footer: {
                    Text(footer(key))
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable { await sports.refresh(league, mode: .table, force: true) }
    }

    private var tableHeader: some View {
        HStack(spacing: 4) {
            cell("#", width: 24, bold: true)
            Text("Team")
                .frame(maxWidth: .infinity, alignment: .leading)
            cell("P", width: 26, bold: true)
            cell("W", width: 26, bold: true)
            cell("D", width: 26, bold: true)
            cell("L", width: 26, bold: true)
            cell("GD", width: 34, bold: true)
            cell("Pts", width: 34, bold: true)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.secondary)
    }

    private func standingRow(_ row: StandingRow) -> some View {
        HStack(spacing: 4) {
            cell("\(row.rank)", width: 24)
            HStack(spacing: 4) {
                if sports.isFavorite(row.team) {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                }
                Text(row.team)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            cell("\(row.played)", width: 26)
            cell("\(row.won)", width: 26)
            cell("\(row.drawn)", width: 26)
            cell("\(row.lost)", width: 26)
            cell("\(row.diff)", width: 34)
            cell("\(row.points)", width: 34, bold: true)
        }
        .font(.subheadline)
    }

    private func cell(_ text: String, width: CGFloat, bold: Bool = false) -> some View {
        Text(text)
            .monospacedDigit()
            .fontWeight(bold ? .semibold : .regular)
            .frame(width: width, alignment: .trailing)
    }

    @ViewBuilder
    private func emptyState(key: String, empty: String) -> some View {
        if sports.loading.contains(key) {
            HStack(spacing: 10) {
                ProgressView()
                Text("Loading")
                    .foregroundStyle(.secondary)
            }
        } else if sports.failed.contains(key) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Could not load. Check your connection.")
                    .foregroundStyle(.secondary)
                Button("Retry") {
                    Task { await load(force: true) }
                }
                .buttonStyle(.borderless)
            }
        } else {
            Text(empty)
                .foregroundStyle(.secondary)
        }
    }

    private func grouped(_ items: [Match]) -> [(String, [Match])] {
        var order: [String] = []
        var buckets: [String: [Match]] = [:]
        for match in items {
            let name = match.series.isEmpty ? "Matches" : match.series
            if buckets[name] == nil {
                order.append(name)
            }
            buckets[name, default: []].append(match)
        }
        return order.map { ($0, buckets[$0] ?? []) }
    }

    private func footer(_ key: String) -> String {
        guard let date = sports.updated[key] else { return "" }
        let time = date.formatted(date: .abbreviated, time: .shortened)
        if sports.failed.contains(key) {
            return "Offline. Showing data saved \(time)."
        }
        return "Updated \(time). Pull down to refresh."
    }

    private func load(force: Bool = false) async {
        guard case .league(let league) = selection else { return }
        let target: SportsMode = (league.isCricket && mode == .table) ? .scores : mode
        await sports.refresh(league, mode: target, force: force)
    }
}

struct FavoritesView: View {
    @EnvironmentObject var sports: SportsStore

    private var favoriteMatches: [Match] {
        sports.favoriteMatches()
    }

    var body: some View {
        List {
            Section("Teams") {
                if sports.favorites.isEmpty {
                    Text("Long-press a match or swipe a table row to favorite a team.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(sports.favorites, id: \.self) { team in
                        Label(team, systemImage: "star.fill")
                            .swipeActions {
                                Button(role: .destructive) {
                                    sports.toggleFavorite(team)
                                } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                    }
                }
            }

            Section {
                Toggle("Remind me before favorite matches", isOn: $sports.autoRemind)
            } footer: {
                Text("A notification arrives 10 minutes before kickoff for upcoming matches you have loaded. Live score alerts are not available.")
            }

            if !favoriteMatches.isEmpty {
                Section("Matches") {
                    ForEach(favoriteMatches) { match in
                        MatchRow(match: match)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .onChange(of: sports.autoRemind) { _, on in
            if on {
                Task { await sports.applyAutoReminders() }
            }
        }
    }
}
