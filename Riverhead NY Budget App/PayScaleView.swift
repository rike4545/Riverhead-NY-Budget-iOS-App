//
//  PayScaleView.swift
//  Riverhead NY Budget App
//
//  "Every step on the pay scales" from the website's /pay-and-inflation/: each of
//  the Town's pay scales, one group at a time, by the year and by the hour, with
//  how many people are on each step. The civilian steps come from the contract
//  (PayAndInflation.swift works them out from the bundled data) and the police
//  ones from the approved 2027 to 2030 schedules (PoliceContracts2027.swift).
//

import SwiftUI

struct PayScaleView: View {
    let data: PayAndInflation
    private let scales: [PayAndInflation.Scale]
    @State private var scaleID: String
    @State private var ladderID: String
    @State private var year: Int

    init(data: PayAndInflation) {
        self.data = data
        let scales = data.scales + [data.policeScale]
        self.scales = scales
        _scaleID = State(initialValue: scales[0].id)
        _ladderID = State(initialValue: Self.busiest(scales[0]))
        _year = State(initialValue: data.now)
    }

    /// The group with the most jobs in it, to open on.
    private static func busiest(_ scale: PayAndInflation.Scale) -> String {
        scale.ladders.reduce(scale.ladders[0]) { $1.titles.count > $0.titles.count ? $1 : $0 }.id
    }

    private var scale: PayAndInflation.Scale { scales.first { $0.id == scaleID } ?? scales[0] }
    private var ladder: PayAndInflation.Ladder { scale.ladders.first { $0.id == ladderID } ?? scale.ladders[0] }
    private var at: Int { scale.years.firstIndex(of: year) ?? 0 }

    var body: some View {
        List {
            Section {
                Picker("Pay scale", selection: $scaleID) {
                    ForEach(scales) { Text($0.name).tag($0.id) }
                }
                Picker("Group", selection: $ladderID) {
                    ForEach(scale.ladders) { Text($0.name).tag($0.id) }
                }
                Picker("Year", selection: $year) {
                    ForEach(scale.years, id: \.self) { Text(String($0)).tag($0) }
                }
            } footer: {
                if !ladder.titles.isEmpty {
                    Text("Jobs in this group: \(ladder.titles.joined(separator: "; ")).")
                } else if scale.id != "police" {
                    Text("No one was in this group in January \(String(data.now)).")
                }
            }
            Section {
                ForEach(ladder.rungs) { rung in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(rung.step).font(.subheadline.weight(.semibold))
                            if rung.people > 0 {
                                Text("\(rung.people) \(rung.people == 1 ? "person" : "people")").font(.caption).foregroundStyle(.muted)
                            }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 1) {
                            Text(rung.pay[at].formatted(.currency(code: "USD").precision(.fractionLength(0)))).font(.subheadline.weight(.bold)).monospacedDigit()
                            if let rate = data.hourly(rung.pay[at], scale.week) {
                                Text("\(perHour(rate)) an hour").font(.caption).foregroundStyle(.muted).monospacedDigit()
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            } header: {
                Label("\(ladder.name), \(String(year))", systemImage: "list.number")
            } footer: {
                Text("On a \(scale.week)-hour week. The people are those on each step in January \(String(data.now)).")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Pay Scales")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scaleID) { _, _ in
            ladderID = Self.busiest(scale)
            if !scale.years.contains(year) { year = data.now }
        }
    }
}

extension PayAndInflation {
    /// The police pay scale, from the approved schedules, with the people on each rate in January 2026.
    var policeScale: Scale {
        func rungs(_ rows: [PoliceContracts2027.Row], _ step: (String) -> String, _ title: (String) -> String) -> [Rung] {
            rows.map { row in
                let people = jobLines.filter { $0.title == title(row.title) && abs($0.pay - row.rates[0]) < 0.02 }.reduce(0) { $0 + $1.people.count }
                return Rung(step: step(row.title), pay: row.rates, people: people)
            }
        }
        let ranks = ["Probationary sergeant": "Police Sergeant", "Sergeant": "Police Sergeant", "Detective sergeant": "Detective Sergeant", "Lieutenant": "Police Lieutenant"]
        return Scale(id: "police", name: "Police", week: 40, years: PoliceContracts2027.years, ladders: [
            Ladder(id: "officer", name: "Police officer", titles: [], rungs: rungs(PoliceContracts2027.pbaOfficers, { $0.replacingOccurrences(of: " officer", with: "") }, { _ in "Police Officer" })),
            Ladder(id: "detective", name: "Detective", titles: [], rungs: rungs(PoliceContracts2027.pbaDetectives, { $0.replacingOccurrences(of: "Detective grade", with: "Grade") }, { $0.replacingOccurrences(of: "Detective grade", with: "Detective, grade") })),
            Ladder(id: "superior", name: "Sergeant and lieutenant", titles: [], rungs: rungs(PoliceContracts2027.soaRanks, { $0 }, { ranks[$0] ?? $0 }))
        ])
    }
}
