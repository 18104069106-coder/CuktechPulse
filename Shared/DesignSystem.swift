import SwiftUI

// MARK: - Authentic Google Material Design 3 (Material You) Color System

public enum MD3 {
    // Surface hierarchy
    public static func surface(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x111318) : Color(hex: 0xF8F9FF)
    }
    public static func surfaceContainerLow(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x191C20) : Color(hex: 0xF2F3FA)
    }
    public static func surfaceContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x1D2024) : Color(hex: 0xECEDF4)
    }
    public static func surfaceContainerHigh(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x282A2F) : Color(hex: 0xE6E8EE)
    }
    public static func surfaceContainerHighest(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x33353A) : Color(hex: 0xE0E2E8)
    }

    // Text & icons on surface
    public static func onSurface(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xE2E2E9) : Color(hex: 0x191C20)
    }
    public static func onSurfaceVariant(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xC4C6D0) : Color(hex: 0x43474E)
    }

    // Primary (Google Blue #0B57D0 / #A8C7FA)
    public static func primary(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xA8C7FA) : Color(hex: 0x0B57D0)
    }
    public static func onPrimary(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x062E6F) : Color(hex: 0xFFFFFF)
    }
    public static func primaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x0842A0) : Color(hex: 0xD3E3FD)
    }
    public static func onPrimaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xD3E3FD) : Color(hex: 0x041E49)
    }

    // Secondary Tonal
    public static func secondaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x3C4758) : Color(hex: 0xD7E3F7)
    }
    public static func onSecondaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xD7E3F7) : Color(hex: 0x101C2B)
    }

    // Tertiary (Google Green / Energy Tonal)
    public static func tertiary(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x6DD58C) : Color(hex: 0x146C2E)
    }
    public static func tertiaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x0F5223) : Color(hex: 0xC4EED0)
    }
    public static func onTertiaryContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xC4EED0) : Color(hex: 0x072711)
    }

    // Error
    public static func error(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xF2B8B5) : Color(hex: 0xB3261E)
    }
    public static func errorContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x8C1D18) : Color(hex: 0xF9DEDC)
    }
    public static func onErrorContainer(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xF9DEDC) : Color(hex: 0x410E0B)
    }

    // Outlines & Inverse Snackbar
    public static func outline(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x8E9099) : Color(hex: 0x74777F)
    }
    public static func outlineVariant(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x44474E) : Color(hex: 0xC4C6D0)
    }
    public static func inverseSurface(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0xE2E2E9) : Color(hex: 0x2E3036)
    }
    public static func inverseOnSurface(_ s: ColorScheme) -> Color {
        s == .dark ? Color(hex: 0x2E3036) : Color(hex: 0xF0F0F7)
    }

    // Distinct Material 3 port segment colors for multi-port distribution track
    public static func portSegmentColor(_ port: PortID, _ s: ColorScheme) -> Color {
        switch port {
        case .c1: return s == .dark ? Color(hex: 0xA8C7FA) : Color(hex: 0x0B57D0)
        case .c2: return s == .dark ? Color(hex: 0x6DD58C) : Color(hex: 0x146C2E)
        case .c3: return s == .dark ? Color(hex: 0x7FCFFF) : Color(hex: 0x00639B)
        case .a:  return s == .dark ? Color(hex: 0xFFBB6E) : Color(hex: 0xB06000)
        }
    }
}

extension Color {
    public init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - MD3 Reusable Components

public struct MD3Badge: View {
    public enum Tone {
        case primary, secondary, tertiary, neutral
    }

    public let text: String
    public let icon: String?
    public let tone: Tone
    @Environment(\.colorScheme) private var scheme

    public init(_ text: String, icon: String? = nil, tone: Tone = .neutral) {
        self.text = text
        self.icon = icon
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(1)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(bgColor)
        )
        .foregroundStyle(fgColor)
    }

    private var bgColor: Color {
        switch tone {
        case .primary:   return MD3.primaryContainer(scheme)
        case .secondary: return MD3.secondaryContainer(scheme)
        case .tertiary:  return MD3.tertiaryContainer(scheme)
        case .neutral:   return MD3.surfaceContainerHighest(scheme)
        }
    }

    private var fgColor: Color {
        switch tone {
        case .primary:   return MD3.onPrimaryContainer(scheme)
        case .secondary: return MD3.onSecondaryContainer(scheme)
        case .tertiary:  return MD3.onTertiaryContainer(scheme)
        case .neutral:   return MD3.onSurfaceVariant(scheme)
        }
    }
}

public struct MD3FilterChip: View {
    public let title: String
    public let selected: Bool
    public let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    public init(_ title: String, selected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.selected = selected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                }
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .padding(.horizontal, selected ? 12 : 14)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(selected ? MD3.secondaryContainer(scheme) : .clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(selected ? .clear : MD3.outlineVariant(scheme), lineWidth: 1)
            )
            .foregroundStyle(selected ? MD3.onSecondaryContainer(scheme) : MD3.onSurfaceVariant(scheme))
        }
        .buttonStyle(.plain)
    }
}

public func formatPower(_ watts: Double) -> String {
    if watts >= 100 {
        return String(format: "%.0f", watts)
    }
    return String(format: "%.1f", watts)
}

public func formatDurationMinutes(_ minutes: Int) -> String {
    if minutes <= 0 { return "关闭" }
    let h = minutes / 60
    let m = minutes % 60
    if h > 0 && m > 0 { return "\(h)时\(m)分" }
    if h > 0 { return "\(h)小时" }
    return "\(m)分钟"
}
