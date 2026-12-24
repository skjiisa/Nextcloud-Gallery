//
//  Haptics.swift
//  Nextcloud Gallery
//

import UIKit

/// Keep gesture feedback local to each view. UIKit haptics are unavailable on visionOS.
@MainActor
final class Haptics {
    #if os(iOS)
    private lazy var selection = UISelectionFeedbackGenerator()
    private lazy var impact = UIImpactFeedbackGenerator(style: .medium)

    func prepareSelection() { selection.prepare() }
    func selectionChanged() { selection.selectionChanged() }
    func prepareImpact() { impact.prepare() }
    func impactOccurred() { impact.impactOccurred() }

    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    #else
    func prepareSelection() {}
    func selectionChanged() {}
    func prepareImpact() {}
    func impactOccurred() {}

    static func success() {}
    static func error() {}
    #endif
}
