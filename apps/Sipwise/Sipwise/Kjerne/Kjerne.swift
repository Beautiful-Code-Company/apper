import SwiftUI

/// Kjerne: the shared design language for all apps.
///
/// Rules in one sentence: black, white and grey do the work, one signal red marks
/// what is active or important, numbers and small labels are set in mono, and nothing
/// is decorated.
///
/// The apps keep a copy of these files in their own folder named `Kjerne`.
/// The master copy lives in `designsystem/Kjerne`. Change the master, then copy it over.
public enum Kjerne {
    public static let version = "1.0"

    /// Spacing on a 4 pt grid.
    public enum Space {
        public static let xxs: CGFloat = 4
        public static let xs: CGFloat = 8
        public static let s: CGFloat = 12
        public static let m: CGFloat = 16
        public static let l: CGFloat = 24
        public static let xl: CGFloat = 32
        public static let xxl: CGFloat = 48
    }

    /// Corner radius. Always used with `.continuous` corners, like Apple.
    public enum Radius {
        /// Thumbnails, small tags.
        public static let small: CGFloat = 6
        /// Text fields, small buttons.
        public static let medium: CGFloat = 10
        /// Cards, big buttons, plan options.
        public static let large: CGFloat = 16
        /// App mark inside the app (same ratio as the iOS app icon mask).
        public static func appMark(size: CGFloat) -> CGFloat { size * 0.2237 }
    }

    /// Line widths. Kjerne uses hairlines instead of shadows.
    public enum Stroke {
        public static let hairline: CGFloat = 0.5
        public static let regular: CGFloat = 1
        public static let selected: CGFloat = 1.5
    }

    /// Fixed sizes.
    public enum Size {
        /// Height of the big primary button.
        public static let buttonHeight: CGFloat = 52
        /// Smallest tap target.
        public static let tapTarget: CGFloat = 44
        /// Diameter of the signal dot.
        public static let dot: CGFloat = 8
    }
}
