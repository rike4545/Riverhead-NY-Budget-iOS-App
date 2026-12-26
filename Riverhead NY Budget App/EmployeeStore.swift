//
//  EmployeeStore.swift
//  Riverhead NY Budget App
//
//  Swift 6 / iOS 17+
//  Town employees' yearly earnings, 2018 to 2023, from Newsday's gross earnings reports. The campaign screens match
//  donors to employees with them.
//

import SwiftUI
import Charts

// MARK: - Models

struct EmployeeYearlyEarnings: Codable, Hashable {
    let gross: Double
    let regular: Double
    let overtime: Double
}

struct Employee: Codable, Identifiable, Hashable {
    var id: String { fileNumber.isEmpty ? name : fileNumber }

    let name: String
    let fileNumber: String
    let hireDate: String
    let status: String
    let terminationDate: String
    let union: String
    let department: String
    let jobTitle: String
    let earnings: [String: EmployeeYearlyEarnings]

    // MARK: Derived helpers

    var displayName: String {
        let parts = name.split(separator: ",", maxSplits: 1)
        if parts.count == 2 {
            return "\(parts[1].trimmingCharacters(in: .whitespaces)) \(parts[0])"
        }
        return name
    }

    var initials: String {
        let words = displayName.split(separator: " ")
        return words.prefix(2).compactMap(\.first).map(String.init).joined()
    }

    var peakGross: Double {
        earnings.values.map(\.gross).max() ?? 0
    }

    var totalGross: Double {
        earnings.values.reduce(0) { $0 + $1.gross }
    }

    var peakYear: String {
        earnings.max(by: { $0.value.gross < $1.value.gross })?.key ?? "—"
    }

    var sortedEarnings: [(year: String, data: EmployeeYearlyEarnings)] {
        earnings.map { (year: $0.key, data: $0.value) }
                .sorted { $0.year < $1.year }
    }

    var statusColor: Color {
        switch status {
        case "Active":     return .inkGreen
        case "Terminated": return .inkRed
        case "Retired":    return .inkBlue
        case "Deceased":   return Color(.systemGray)
        case "Leave":      return .inkOrange
        default:           return Color(.systemGray2)
        }
    }

    var statusSymbol: String {
        switch status {
        case "Active":     return "checkmark.circle.fill"
        case "Terminated": return "xmark.circle.fill"
        case "Retired":    return "moon.fill"
        case "Deceased":   return "heart.fill"
        case "Leave":      return "clock.fill"
        default:           return "circle.fill"
        }
    }

    var laborGroup: LaborGroup {
        LaborGroup.infer(department: department, title: jobTitle, unionCode: union, defaultGroup: .exempt)
    }

    var bargainingUnitCode: String {
        switch laborGroup {
        case .pba: return "PBA"
        case .soa: return "SOA"
        case .csea: return "CSE"
        case .exempt: return "EXEMPT"
        }
    }

    var bargainingUnitLabel: String {
        switch laborGroup {
        case .pba: return "Police Benevolent Assoc."
        case .soa: return "Superior Officers Assoc."
        case .csea: return "CSEA"
        case .exempt: return "Exempt"
        }
    }

    var unionFullName: String {
        switch bargainingUnitCode {
        case "PBA": return "Police Benevolent Assoc."
        case "CSE": return "CSEA"
        case "SOA": return "Superior Officers Assoc."
        case "EXEMPT": return "Exempt"
        default:    return bargainingUnitLabel
        }
    }

    var countsAsActiveEmployee: Bool {
        status.trimmingCharacters(in: .whitespacesAndNewlines).localizedCaseInsensitiveCompare("Active") == .orderedSame
        && terminationDate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var avatarGradient: LinearGradient {
        let palettes: [[Color]] = [
            [Color(red: 0.22, green: 0.35, blue: 0.78), Color(red: 0.12, green: 0.22, blue: 0.55)],
            [Color(red: 0.55, green: 0.22, blue: 0.78), Color(red: 0.35, green: 0.12, blue: 0.55)],
            [Color(red: 0.78, green: 0.22, blue: 0.38), Color(red: 0.55, green: 0.12, blue: 0.25)],
            [Color(red: 0.18, green: 0.62, blue: 0.55), Color(red: 0.10, green: 0.40, blue: 0.35)],
            [Color(red: 0.75, green: 0.45, blue: 0.08), Color(red: 0.55, green: 0.28, blue: 0.05)],
            [Color(red: 0.10, green: 0.48, blue: 0.72), Color(red: 0.06, green: 0.28, blue: 0.50)],
        ]
        let idx = abs(name.hashValue) % palettes.count
        let pair = palettes[idx]
        return LinearGradient(colors: pair, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Store

@MainActor
final class EmployeeStore: ObservableObject {
    static let shared = EmployeeStore()

    @Published private(set) var employees: [Employee] = []
    @Published private(set) var isLoaded = false

    private init() {
        Task.detached(priority: .userInitiated) {
            let decoded = Self.decode()
            await MainActor.run {
                self.employees = decoded
                self.isLoaded = true
            }
        }
    }

    private nonisolated static func decode() -> [Employee] {
        guard let data = employeeJSON.data(using: .utf8) else { return [] }
        let decoded = (try? JSONDecoder().decode([Employee].self, from: data)) ?? []
        return deduplicated(decoded)
    }

    private nonisolated static func deduplicated(_ employees: [Employee]) -> [Employee] {
        let idMerged = mergeGroups(
            employees,
            key: { stableEmployeeID($0) },
            shouldMerge: { $0 != nil }
        )
        return mergeGroups(
            idMerged,
            key: { canonicalNameKey($0.name) },
            shouldMerge: { key in
                guard let key, !key.isEmpty else { return false }
                let matches = idMerged.filter { canonicalNameKey($0.name) == key }
                guard matches.count > 1 else { return false }
                return hasNoOverlappingEarningYears(matches)
            }
        )
    }

    private nonisolated static func mergeGroups(
        _ employees: [Employee],
        key: (Employee) -> String?,
        shouldMerge: (String?) -> Bool
    ) -> [Employee] {
        var grouped: [String: [Employee]] = [:]
        var passthrough: [Employee] = []

        for employee in employees {
            guard let groupKey = key(employee), shouldMerge(groupKey) else {
                passthrough.append(employee)
                continue
            }
            grouped[groupKey, default: []].append(employee)
        }

        let merged = grouped.values.map { group in
            group.count == 1 ? group[0] : merge(group)
        }
        return (passthrough + merged).sorted { $0.displayName < $1.displayName }
    }

    private nonisolated static func merge(_ employees: [Employee]) -> Employee {
        let preferred = employees.max { lhs, rhs in
            latestYear(lhs) < latestYear(rhs)
        } ?? employees[0]
        let oldest = employees.min { lhs, rhs in
            hireDateSortKey(lhs.hireDate) < hireDateSortKey(rhs.hireDate)
        } ?? preferred
        let stableID = employees.compactMap(stableEmployeeID).sorted().first
        var earnings: [String: EmployeeYearlyEarnings] = [:]

        for employee in employees {
            for (year, value) in employee.earnings {
                if let existing = earnings[year] {
                    earnings[year] = value.gross >= existing.gross ? value : existing
                } else {
                    earnings[year] = value
                }
            }
        }

        return Employee(
            name: preferred.name,
            fileNumber: stableID ?? preferred.fileNumber,
            hireDate: oldest.hireDate.isEmpty ? preferred.hireDate : oldest.hireDate,
            status: preferred.status,
            terminationDate: preferred.terminationDate,
            union: preferred.union.isEmpty ? employees.first { !$0.union.isEmpty }?.union ?? "" : preferred.union,
            department: preferred.department.isEmpty ? employees.first { !$0.department.isEmpty }?.department ?? "" : preferred.department,
            jobTitle: preferred.jobTitle.isEmpty ? employees.first { !$0.jobTitle.isEmpty }?.jobTitle ?? "" : preferred.jobTitle,
            earnings: earnings
        )
    }

    private nonisolated static func stableEmployeeID(_ employee: Employee) -> String? {
        let id = employee.fileNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !id.isEmpty, id != employee.name else { return nil }
        return id
    }

    private nonisolated static func latestYear(_ employee: Employee) -> Int {
        employee.earnings.keys.compactMap(Int.init).max() ?? 0
    }

    private nonisolated static func hireDateSortKey(_ value: String) -> Int {
        let parts = value.split(separator: "/").compactMap { Int($0) }
        guard parts.count == 3 else { return Int.max }
        return parts[2] * 10_000 + parts[0] * 100 + parts[1]
    }

    private nonisolated static func canonicalNameKey(_ name: String) -> String? {
        let cleaned = name
            .lowercased()
            .replacingOccurrences(of: "[^a-z, ]", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let pieces = cleaned.split(separator: ",", maxSplits: 1).map(String.init)
        guard pieces.count == 2 else { return nil }
        let first = pieces[1].split(separator: " ").first.map(String.init) ?? ""
        guard !pieces[0].isEmpty, !first.isEmpty else { return nil }
        return "\(pieces[0]),\(first)"
    }

    private nonisolated static func hasNoOverlappingEarningYears(_ employees: [Employee]) -> Bool {
        var years = Set<String>()
        for employee in employees {
            for year in employee.earnings.keys {
                if years.contains(year) { return false }
                years.insert(year)
            }
        }
        return true
    }
}
