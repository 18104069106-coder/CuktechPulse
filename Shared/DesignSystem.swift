import SwiftUI

// MARK: - Material 3 Expressive + Google Gemini Aurora Design Tokens

public enum MD3 {
    // Google Gemini / Pixel Aurora palette
    public static let geminiBlue   = Color(red: 0.26, green: 0.52, blue: 0.96) // #4285F4
    public static let auroraViolet = Color(red: 0.55, green: 0.36, blue: 0.96) // #8B5CF6
    public static let cyanSpark    = Color(red: 0.02, green: 0.71, blue: 0.83) // #06B6D4
    public static let coralGlow    = Color(red: 0.93, green: 0.29, blue: 0.60) // #EC4899
    public static let mintLive     = Color(red: 0.13, green: 0.77, blue: 0.52) // #22C58B

    public static let auroraColors: [Color] = [
        geminiBlue,
        auroraViolet,
        coralGlow,
        cyanSpark,
        geminiBlue,
    ]

    public static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.055, green: 0.063, blue: 0.086) // #0E1016
            : Color(red: 0.961, green: 0.969, blue: 0.988) // #F5F7FC
    }

    public static func surfaceContainer(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.098, green: 0.114, blue: 0.153) // #191D27
            : Color.white
    }

    public static func surfaceContainerHigh(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.133, green: 0.153, blue: 0.204) // #222734
            : Color(red: 0.925, green: 0.941, blue: 0.976) // #ECF0F9
    }

    public static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color.black.opacity(0.06)
    }

    public static func secondaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.62) : Color.black.opacity(0.55)
    }
}

// MARK: - Animated Google Aurora Glow (iOS 18 MeshGradient + iOS 17 AngularGradient Fallback)

public struct AuroraGlowCanvas: View {
    public let intensity: Double // 0.0 (idle) ... 1.0 (120W peak)
    public let animate: Bool
    @Environment(\.colorScheme) private var scheme

    public init(intensity: Double, animate: Bool = true) {
        self.intensity = max(0, min(1, intensity))
        self.animate = animate
    }

    public var body: some View {
        if animate {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                glowLayer(phase: t * (0.45 + intensity * 0.55))
            }
        } else {
            glowLayer(phase: 0.8)
        }
    }

    @ViewBuilder
    private func glowLayer(phase: Double) -> some View {
        let baseOpacity = scheme == .dark
            ? (0.28 + intensity * 0.44)
            : (0.18 + intensity * 0.30)

        if #available(iOS 18.0, *) {
            let dx = Float(sin(phase) * 0.16)
            let dy = Float(cos(phase * 0.8) * 0.14)
            let meshPoints: [SIMD2<Float>] = [
                SIMD2<Float>(0.0, 0.0), SIMD2<Float>(0.5 + dx * 0.5, 0.0), SIMD2<Float>(1.0, 0.0),
                SIMD2<Float>(0.0, 0.5 + dy), SIMD2<Float>(0.5 + dx, 0.5 - dy), SIMD2<Float>(1.0, 0.5 - dx),
                SIMD2<Float>(0.0, 1.0), SIMD2<Float>(0.5 - dx * 0.5, 1.0), SIMD2<Float>(1.0, 1.0),
            ]
            let meshColors: [Color] = [
                MD3.geminiBlue.opacity(baseOpacity),
                MD3.auroraViolet.opacity(baseOpacity * 0.95),
                MD3.cyanSpark.opacity(baseOpacity * 0.85),
                MD3.cyanSpark.opacity(baseOpacity * 0.75),
                MD3.coralGlow.opacity(baseOpacity * (0.65 + intensity * 0.35)),
                MD3.geminiBlue.opacity(baseOpacity * 0.9),
                MD3.auroraViolet.opacity(baseOpacity * 0.65),
                MD3.geminiBlue.opacity(baseOpacity * 0.75),
                MD3.cyanSpark.opacity(baseOpacity * 0.8),
            ]
            MeshGradient(
                width: 3,
                height: 3,
                points: meshPoints,
                colors: meshColors
            )
        } else {
            ZStack {
                AngularGradient(
                    colors: MD3.auroraColors,
                    center: .center,
                    angle: .degrees((phase * 42).truncatingRemainder(dividingBy: 360))
                )
                .opacity(baseOpacity)
                .blur(radius: 36)

                RadialGradient(
                    colors: [
                        MD3.geminiBlue.opacity(baseOpacity * 0.7),
                        MD3.auroraViolet.opacity(baseOpacity * 0.35),
                        .clear,
                    ],
                    center: .topLeading,
                    startRadius: 10,
                    endRadius: 240
                )
            }
        }
    }
}

public struct AuroraRingStroke: View {
    public let cornerRadius: CGFloat
    public let intensity: Double
    public let lineWidth: CGFloat
    public let animate: Bool

    public init(cornerRadius: CGFloat = 30, intensity: Double = 0.6, lineWidth: CGFloat = 1.6, animate: Bool = true) {
        self.cornerRadius = cornerRadius
        self.intensity = max(0, min(1, intensity))
        self.lineWidth = lineWidth
        self.animate = animate
    }

    public var body: some View {
        if animate {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                let deg = (timeline.date.timeIntervalSinceReferenceDate * (36 + intensity * 48))
                    .truncatingRemainder(dividingBy: 360)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        AngularGradient(
                            colors: MD3.auroraColors,
                            center: .center,
                            angle: .degrees(deg)
                        ),
                        lineWidth: lineWidth
                    )
                    .opacity(0.35 + intensity * 0.65)
            }
        } else {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [MD3.geminiBlue, MD3.auroraViolet, MD3.coralGlow, MD3.cyanSpark],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth
                )
                .opacity(0.45 + intensity * 0.55)
        }
    }
}

public struct WidgetAuroraBorder: View {
    public let intensity: Double
    public let lineWidth: CGFloat

    public init(intensity: Double = 0.6, lineWidth: CGFloat = 1.6) {
        self.intensity = max(0, min(1, intensity))
        self.lineWidth = lineWidth
    }

    public var body: some View {
        ContainerRelativeShape()
            .strokeBorder(
                LinearGradient(
                    colors: [MD3.geminiBlue, MD3.auroraViolet, MD3.coralGlow, MD3.cyanSpark],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: lineWidth
            )
            .padding(0.5)
            .opacity(0.45 + intensity * 0.55)
    }
}

public struct ProtocolPill: View {
    public let text: String
    public let active: Bool
    public let accent: Color
    @Environment(\.colorScheme) private var scheme

    public init(text: String, active: Bool, accent: Color) {
        self.text = text
        self.active = active
        self.accent = accent
    }

    public var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .padding(.horizontal, 9)
            .padding(.vertical, 3.5)
            .background(
                Capsule(style: .continuous)
                    .fill(active ? accent.opacity(scheme == .dark ? 0.28 : 0.16) : MD3.surfaceContainerHigh(scheme))
            )
            .foregroundStyle(active ? accent : MD3.secondaryText(scheme))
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
