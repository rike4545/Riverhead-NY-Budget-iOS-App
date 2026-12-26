//
//  InternetServiceLogView.swift
//  Riverhead NY Budget App
//
//  A reader's own log of internet service: outages, slow speeds, price rises and franchise questions, with a sum of the
//  monthly bill. Everything typed here stays on the device.
//

import Combine
import SwiftUI

struct InternetServiceLogView: View {

    @StateObject private var logStore = BroadbandLogStore()

    // Bill calculator inputs
    @State private var basePrice: String = ""
    @State private var equipmentFees: String = ""
    @State private var taxesFees: String = ""

    // Log UI
    @State private var showAddLog: Bool = false
    @State private var filterScope: BroadbandScopeFilter = .policyAndService
    @State private var filterStatus: BroadbandStatusFilter = .open
    @State private var query: String = ""

    private var monthlyTotal: Double {
        (Double(basePrice) ?? 0) + (Double(equipmentFees) ?? 0) + (Double(taxesFees) ?? 0)
    }

    var body: some View {
        PageList(
            "Internet service log",
            topic: .taxes,
            intro: "Keep a dated record of outages, slow service and price rises, to show the company or the Town. It stays on this device."
        ) {

            // Filters
            Section {
                TextField("Search (provider, neighborhood, notes)…", text: $query)
                    .textFieldStyle(.roundedBorder)

                Picker("Scope", selection: $filterScope) {
                    ForEach(BroadbandScopeFilter.allCases) { f in
                        Text(f.label).tag(f)
                    }
                }
                .pickerStyle(.segmented)

                Picker("Status", selection: $filterStatus) {
                    ForEach(BroadbandStatusFilter.allCases) { f in
                        Text(f.label).tag(f)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("\(filtered.count) item(s)")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                    Spacer()
                    Button {
                        showAddLog = true
                    } label: {
                        Label("Add", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.borderless)
                }
            }

            // Log list
            Section("Items") {
                if filtered.isEmpty {
                    ContentUnavailableView(
                        "No matches",
                        systemImage: "wifi",
                        description: Text(logStore.entries.isEmpty ? "Add a policy item (franchise/competition) or a service log." : "Try different filters or search text.")
                    )
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(filtered) { entry in
                        BroadbandLogRow(entry: entry) {
                            logStore.toggleResolved(entry.id)
                        }
                    }
                    .onDelete { idx in
                        let ids = idx.map { filtered[$0].id }
                        logStore.delete(ids: ids)
                    }
                }
            }

            // Franchise levers (policy checklist)
            Section("Franchise & competition levers (plain language)") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("If Riverhead is reviewing or renegotiating an Optimum franchise agreement, these are the knobs that usually matter when the goal is more competition and better service.")
                        .font(.footnote)
                        .foregroundStyle(.muted)

                    FactRow("Non‑exclusivity", "Confirm the agreement is non‑exclusive and does not create barriers for other providers to serve residents.")
                    FactRow("Rights‑of‑way & permitting", "Speed and predictability of ROW permits often determines whether competitors expand. Track timelines, bottlenecks, and standard conditions.")
                    FactRow("Pole attachments", "Pole access, make‑ready timelines, and cost transparency can enable/limit fiber buildout. Track utilities coordination and delays.")
                    FactRow("Buildout expectations", "If the Town wants broader coverage or upgrades, define measurable buildout milestones and reporting.")
                    FactRow("Performance reporting", "Require periodic reporting of outages, restoration times, customer complaints, and speeds (where feasible) — and publish a dashboard.")
                    FactRow("Consumer protection", "Clear escalation path for residents, billing dispute standards, and service credits during prolonged outages.")
                    FactRow("Enforcement & remedies", "Define consequences for non‑compliance (fees, cure periods, reporting requirements, audits).")
                    FactRow("Public interest commitments", "Public building connectivity, PEG/community channels, or technology grants — ensure deliverables are measurable and tracked.")
                }
                .padding(.vertical, 4)
            }

            // Bill calculator
            Section("Monthly bill calculator") {
                VStack(alignment: .leading, spacing: 10) {
                    AmountField(label: "Base price", placeholder: "e.g., 80", text: $basePrice)
                    AmountField(label: "Equipment fees", placeholder: "e.g., 15", text: $equipmentFees)
                    AmountField(label: "Taxes & other fees", placeholder: "e.g., 12", text: $taxesFees)

                    Divider()

                    HStack {
                        Text("Estimated monthly total")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(monthlyTotal, format: .currency(code: "USD"))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }

                    HStack {
                        Button("Reset") {
                            basePrice = ""
                            equipmentFees = ""
                            taxesFees = ""
                        }
                        .buttonStyle(.borderless)

                        Spacer()

                        Button {
                            // quick action: log this bill as a policy/service note
                            let note = "Estimated bill: " + (NumberFormatter.currency0.string(from: monthlyTotal as NSNumber) ?? String(format: "%.0f", monthlyTotal))
                            let entry = BroadbandLogEntry(
                                scope: .service,
                                topic: .pricing,
                                provider: "Optimum (or other)",
                                neighborhood: "",
                                notes: note,
                                link: nil,
                                resolved: false,
                                measuredDownMbps: nil,
                                measuredUpMbps: nil,
                                date: .now
                            )
                            logStore.add(entry)
                        } label: {
                            Label("Log this bill", systemImage: "plus")
                        }
                        .buttonStyle(.borderless)
                    }
                }
                .padding(.vertical, 4)
            }

            // Safety / disclaimers
            Section {
                Text("Disclaimer: This toolkit is an informational organizer. It is not legal advice. Always confirm the current franchise terms, state rules, and ROW/pole processes with official sources and counsel.")
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .sheet(isPresented: $showAddLog) {
            AddBroadbandItemSheet { entry in
                logStore.add(entry)
            } addOptimumTemplate: {
                logStore.add(BroadbandLogEntry.templateOptimumCompetitionDiscussion())
            }
        }
    }

    private var filtered: [BroadbandLogEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return logStore.entries
            .filter { entry in
                // Scope filter
                guard filterScope.accepts(entry.scope) else { return false }
                // Status filter
                guard filterStatus.accepts(entry.resolved) else { return false }

                if q.isEmpty { return true }
                return entry.provider.lowercased().contains(q)
                    || entry.neighborhood.lowercased().contains(q)
                    || entry.notes.lowercased().contains(q)
                    || entry.topic.rawValue.lowercased().contains(q)
            }
            .sorted { a, b in
                // Open first, newest first
                if a.resolved != b.resolved { return a.resolved == false }
                return a.date > b.date
            }
    }
}

// MARK: - Models

private enum BroadbandScope: String, Codable, CaseIterable, Identifiable {
    case policy = "Policy"
    case service = "Service"
    var id: String { rawValue }
}

private enum BroadbandTopic: String, Codable, CaseIterable, Identifiable {
    // Policy topics
    case franchiseAgreement = "Franchise agreement"
    case competitionAccess = "Competition / competitor access"
    case rightOfWayPermitting = "ROW permitting"
    case poleAttachments = "Pole attachments"
    case buildout = "Buildout expectations"
    case reporting = "Reporting & transparency"

    // Service topics
    case speedReliability = "Speed / reliability"
    case outage = "Outage"
    case pricing = "Pricing / billing"
    case other = "Other"

    var id: String { rawValue }

    var defaultScope: BroadbandScope {
        switch self {
        case .franchiseAgreement, .competitionAccess, .rightOfWayPermitting, .poleAttachments, .buildout, .reporting:
            return .policy
        case .speedReliability, .outage, .pricing, .other:
            return .service
        }
    }
}

private struct BroadbandLogEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var scope: BroadbandScope
    var topic: BroadbandTopic

    var provider: String
    var neighborhood: String
    var notes: String
    var link: String?

    var resolved: Bool

    // Optional measured data (resident logs)
    var measuredDownMbps: Double?
    var measuredUpMbps: Double?

    var date: Date

    static func templateOptimumCompetitionDiscussion() -> BroadbandLogEntry {
        BroadbandLogEntry(
            scope: .policy,
            topic: .competitionAccess,
            provider: "Optimum (franchise)",
            neighborhood: "Town-wide",
            notes: [
                "Policy question: How can Riverhead structure ROW access, permitting, and reporting so more competitors (e.g., Verizon) can expand service?",
                "",
                "Notes to capture:",
                "• What is the current franchise term and renewal timeline?",
                "• Is the agreement explicitly non‑exclusive? Any practical barriers?",
                "• Average ROW permit time; common reasons for delays.",
                "• Pole attachment / make‑ready delays (utility coordination).",
                "• Buildout expectations and public reporting (outages, complaints, speeds).",
                "• Resident complaint escalation path + enforcement mechanisms."
            ].joined(separator: "\n"),
            link: nil,
            resolved: false,
            measuredDownMbps: nil,
            measuredUpMbps: nil,
            date: .now
        )
    }
}

// MARK: - Store

@MainActor
private final class BroadbandLogStore: ObservableObject {
    @Published private(set) var entries: [BroadbandLogEntry] = []

    private var saveTask: Task<Void, Never>?
    private var cancellable: AnyCancellable?

    init() {
        cancellable = objectWillChange.sink { [weak self] _ in
            self?.scheduleSave()
        }
        load()
        if entries.isEmpty {
            // Seed a policy starter so the screen isn't blank on first run.
            entries = [BroadbandLogEntry.templateOptimumCompetitionDiscussion()]
        }
    }

    func add(_ entry: BroadbandLogEntry) {
        entries.insert(entry, at: 0)
        scheduleSave()
    }

    func toggleResolved(_ id: UUID) {
        guard let idx = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[idx].resolved.toggle()
        scheduleSave()
    }

    func delete(ids: [UUID]) {
        guard !ids.isEmpty else { return }
        entries.removeAll { ids.contains($0.id) }
        scheduleSave()
    }

    func clear() {
        entries.removeAll()
        scheduleSave()
    }

    // MARK: Persistence

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000)
            saveNow()
        }
    }

    private func storeURL() -> URL {
        let dir = RBAppDirectories.applicationSupportDirectory(appFolder: "RiverheadNYBudgetApp")
        return dir.appendingPathComponent("broadband_log_v2.json")
    }

    private func load() {
        let url = storeURL()
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder.rb.decode([BroadbandLogEntry].self, from: data)
            self.entries = decoded
        } catch {
            // ignore corrupt cache
        }
    }

    private func saveNow() {
        let url = storeURL()
        do {
            let data = try JSONEncoder.rb.encode(entries)
            try data.write(to: url, options: [.atomic])
        } catch {
            // ignore; app should still run
        }
    }
}

private extension JSONEncoder {
    static var rb: JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        return e
    }
}

private extension JSONDecoder {
    static var rb: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}

private extension NumberFormatter {
    static let currency0: NumberFormatter = {
        let nf = NumberFormatter()
        nf.numberStyle = .currency
        nf.maximumFractionDigits = 0
        return nf
    }()
}

// MARK: - Filters

private enum BroadbandScopeFilter: String, CaseIterable, Identifiable {
    case policyAndService = "All"
    case policy = "Policy"
    case service = "Service"

    var id: String { rawValue }
    var label: String { rawValue }

    func accepts(_ scope: BroadbandScope) -> Bool {
        switch self {
        case .policyAndService: return true
        case .policy: return scope == .policy
        case .service: return scope == .service
        }
    }
}

private enum BroadbandStatusFilter: String, CaseIterable, Identifiable {
    case open = "Open"
    case resolved = "Resolved"
    case all = "All"

    var id: String { rawValue }
    var label: String { rawValue }

    func accepts(_ isResolved: Bool) -> Bool {
        switch self {
        case .open: return !isResolved
        case .resolved: return isResolved
        case .all: return true
        }
    }
}

// MARK: - Add Sheet

private struct AddBroadbandItemSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onAdd: (BroadbandLogEntry) -> Void
    let addOptimumTemplate: () -> Void

    @State private var scope: BroadbandScope = .policy
    @State private var topic: BroadbandTopic = .competitionAccess

    @State private var provider: String = "Optimum"
    @State private var neighborhood: String = ""
    @State private var notes: String = ""

    @State private var link: String = ""
    @State private var resolved: Bool = false

    @State private var down: String = ""
    @State private var up: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        addOptimumTemplate()
                        dismiss()
                    } label: {
                        Label("Add Optimum franchise + competition template", systemImage: "doc.badge.plus")
                    }
                }

                Section("Scope & topic") {
                    Picker("Scope", selection: $scope) {
                        ForEach(BroadbandScope.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }

                    Picker("Topic", selection: $topic) {
                        ForEach(BroadbandTopic.allCases) { t in
                            Text(t.rawValue).tag(t)
                        }
                    }
                    .onChange(of: topic) { _, newValue in
                        // Auto-align scope with topic unless user already set a different scope intentionally.
                        scope = newValue.defaultScope
                    }
                }

                Section("Details") {
                    TextField("Provider / Counterparty", text: $provider)
                    TextField("Neighborhood / Hamlet", text: $neighborhood)
                    TextField("Link (optional)", text: $link)

                    Toggle("Resolved", isOn: $resolved)

                    TextEditor(text: $notes)
                        .frame(minHeight: 120)
                        .overlay(alignment: .topLeading) {
                            if notes.isEmpty {
                                Text("Notes… (meeting dates, key points, requests, evidence)")
                                    .foregroundStyle(.muted)
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                            }
                        }
                }

                Section("Measured speeds (optional)") {
                    TextField("Down Mbps", text: $down).keyboardType(.decimalPad)
                    TextField("Up Mbps", text: $up).keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Add Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Add") { add() }
                        .disabled(provider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func add() {
        let entry = BroadbandLogEntry(
            scope: scope,
            topic: topic,
            provider: provider.trimmingCharacters(in: .whitespacesAndNewlines),
            neighborhood: neighborhood.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            link: link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : link.trimmingCharacters(in: .whitespacesAndNewlines),
            resolved: resolved,
            measuredDownMbps: Double(down),
            measuredUpMbps: Double(up),
            date: .now
        )
        onAdd(entry)
        dismiss()
    }
}

// MARK: - Row

private struct BroadbandLogRow: View {
    let entry: BroadbandLogEntry
    let toggleResolved: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.topic.rawValue)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 10)
                Text(entry.scope.rawValue)
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(entry.scope == .policy ? Color.inkBlue.opacity(0.15) : Color.inkOrange.opacity(0.15)))
                    .foregroundStyle(entry.scope == .policy ? .inkBlue : .inkOrange)
            }

            HStack(spacing: 8) {
                Text(entry.provider)
                    .font(.footnote)
                    .foregroundStyle(.muted)
                if !entry.neighborhood.isEmpty {
                    Text("• \(entry.neighborhood)")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }
                Spacer()
                Text(entry.date, format: .dateTime.year().month().day())
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }

            if !entry.notes.isEmpty {
                Text(entry.notes)
                    .font(.footnote)
                    .foregroundStyle(.muted)
                    .lineLimit(4)
            }

            if entry.measuredDownMbps != nil || entry.measuredUpMbps != nil {
                HStack(spacing: 12) {
                    if let d = entry.measuredDownMbps {
                        Text("Down \(d, specifier: "%.0f") Mbps")
                            .font(.footnote)
                            .foregroundStyle(.muted)
                    }
                    if let u = entry.measuredUpMbps {
                        Text("Up \(u, specifier: "%.0f") Mbps")
                            .font(.footnote)
                            .foregroundStyle(.muted)
                    }
                    Spacer()
                }
            }

            HStack {
                Text(entry.resolved ? "Resolved" : "Open")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(entry.resolved ? Color.inkGreen.opacity(0.18) : Color.gray.opacity(0.14)))
                    .foregroundStyle(entry.resolved ? .inkGreen : .muted)

                Spacer()

                Button(entry.resolved ? "Mark open" : "Mark resolved") {
                    toggleResolved()
                }
                .font(.footnote)
                .buttonStyle(.borderless)
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Small UI Helpers

private struct FactRow: View {
    let title: String
    let bodyText: String
    init(_ title: String, _ bodyText: String) {
        self.title = title
        self.bodyText = bodyText
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(bodyText).font(.footnote).foregroundStyle(.muted)
        }
        .padding(.vertical, 4)
    }
}

private struct AmountField: View {
    let label: String
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            TextField(placeholder, text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .textFieldStyle(.roundedBorder)
                .frame(width: 130)
        }
        .font(.callout)
    }
}

#Preview {
    NavigationStack {
        InternetServiceLogView()
    }
}
