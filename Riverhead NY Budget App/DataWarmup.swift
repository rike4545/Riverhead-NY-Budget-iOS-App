//
//  DataWarmup.swift
//  Riverhead NY Budget App
//
//  The largest bundled datasets are decoded lazily. Warm them only after the
//  first screen has had time to render, and yield between datasets so launch
//  stays responsive and the process does not compete with SwiftUI's first
//  layout/animation work.
//
//  Each dataset remains a static let: initialization is still performed once
//  and shared safely with whichever screen requests it first.
//

import Foundation

enum DataWarmup {
    static func start() {
        Task.detached(priority: .background) {
            // Do not make cold launch compete with bulk JSON decoding. This
            // work is an optimization for later navigation, never a launch
            // prerequisite.
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled else { return }

            _ = PayrollData.rows.count
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = OvertimeStaffing.trends.count
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = OvertimeStaffing.individualCheck.recordsChecked
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = SeparationPay.summary
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = SupplementData.lines.count
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = SupplementData.outliers
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = SupplementData.reductions
            await Task.yield()
            guard !Task.isCancelled else { return }

            _ = SupplementData.history
        }
    }
}
