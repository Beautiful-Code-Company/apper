import SwiftUI
import UIKit

public extension View {
    /// Put this once on the app's root view. Sets the tint to ink, so links, toolbar
    /// buttons, tab bar and list buttons are monochrome. The asset catalog's
    /// AccentColor should also be ink (see the design guide), so system parts match.
    func kjerneTheme() -> some View {
        self.tint(Color.kInk)
    }

    /// For toggles: Kjerne toggles are signal red when on.
    func kToggleTint() -> some View {
        self.tint(Color.kSignal)
    }
}

/// Short haptic feedback in the same feel across apps.
public enum KHaptics {
    /// A light tick, for selecting something.
    public static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
    /// A firm tap, for completing a step (a set is done, a scan is saved).
    public static func complete() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
    /// Success, for finishing something big (a workout, a purchase).
    public static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
