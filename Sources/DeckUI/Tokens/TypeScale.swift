import SwiftUI

public enum TypeScale {
    public static var clock: Font { .system(size: 34, weight: .semibold) }
    public static var now: Font { .system(size: 26, weight: .semibold) }
    public static var cardTitle: Font { .system(size: 15, weight: .semibold) }
    public static var todoTitle: Font { .system(size: 14.5, weight: .medium) }
    public static var doneTitle: Font { .system(size: 14) }
    public static var eventTitle: Font { .system(size: 14, weight: .medium) }
    public static var body: Font { .system(size: 13) }
    public static var time: Font { .system(size: 12.5).monospacedDigit() }
    public static var label: Font { .system(size: 12, weight: .semibold) }
    public static var caption: Font { .system(size: 12).monospacedDigit() }
    public static var meta: Font { .system(size: 11.5) }
    public static var keycap: Font { .system(size: 11, weight: .medium) }
    public static let labelTracking: CGFloat = 0.72
}
