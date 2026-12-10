//
//  MotionAware.swift
//  Riverhead NY Budget App
//
//  Animations that respect Settings > Accessibility > Motion > Reduce Motion.
//  With Reduce Motion on, the change happens at once instead of sliding,
//  springing or counting, which is what Apple's guidance asks of motion that
//  only decorates a state change. Use these in place of withAnimation and
//  .animation(_:value:) so every new animation gets the check for free.
//

import SwiftUI
import UIKit

/// `withAnimation`, skipped when the person has turned on Reduce Motion.
@MainActor
@discardableResult
func withMotionAnimation<Result>(_ animation: Animation? = .default, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, body)
}

private struct MotionAwareAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation?
    let value: Value

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

extension View {
    /// `.animation(_:value:)`, switched off when Reduce Motion is on.
    func motionAnimation<Value: Equatable>(_ animation: Animation?, value: Value) -> some View {
        modifier(MotionAwareAnimation(animation: animation, value: value))
    }
}
