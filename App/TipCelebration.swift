// Adapted from FolikPDF (MIT), Copyright (c) 2026 X3N LLC.
import SwiftUI

struct TipCelebration: View {
    let tier: TextTipTier
    let reduceMotion: Bool
    @Environment(\.colorScheme) private var appearance
    @State private var start: Date?
    @State private var settled = false
    @ScaledMetric(relativeTo: .title3) private var iconSize = 66.0
    private static let duration = 2.2

    var body: some View {
        Group {
            if reduceMotion || settled {
                frame(at: Self.duration)
            } else if let start {
                TimelineView(.animation(minimumInterval: 1.0 / 60)) { context in
                    frame(at: min(Self.duration, max(0, context.date.timeIntervalSince(start))))
                }
            } else {
                frame(at: 0)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: max(112, min(iconSize, 92) + 24))
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task(id: reduceMotion) {
            guard !reduceMotion, !settled else { return }
            start = .now
            do {
                try await Task.sleep(for: .seconds(Self.duration))
                settled = true
                start = nil
            } catch {
                // SwiftUI cancels the clock when the card disappears or motion is disabled.
            }
        }
    }

    private var blue: Color {
        appearance == .dark ? Color(red: 0.44, green: 0.66, blue: 1) : Color.accentColor
    }

    private func frame(at time: Double) -> some View {
        let energy = pow(max(0, 1 - time / Self.duration), 2) * min(time / 0.16, 1)
        let scale = time < 0.9 ? 1 - 0.58 * exp(-5.8 * time) * cos(13 * time) : 1
        return ZStack {
            Circle()
                .fill(.radialGradient(colors: [blue.opacity(0.13 + 0.19 * energy), .clear],
                                      center: .center, startRadius: 6, endRadius: 54))
                .frame(width: 108, height: 108)
            if time < Self.duration {
                ring(at: time, delay: 0.06, lifetime: 0.91, strength: 0.54)
                ring(at: time, delay: 0.31, lifetime: 1.01, strength: 0.33)
                Canvas { context, size in
                    drawParticles(in: context, size: size, time: time)
                }
                .accessibilityIdentifier("settings.tip.particles")
            }
            tier.icon(size: min(iconSize, 92))
                .scaleEffect(scale)
                .opacity(min(1, 0.35 + time * 5))
        }
    }

    private func ring(at time: Double, delay: Double, lifetime: Double, strength: Double) -> some View {
        let progress = (time - delay) / lifetime
        let p = min(1, max(0, progress))
        return Circle()
            .strokeBorder(blue, lineWidth: 1.25)
            .frame(width: 56, height: 56)
            .scaleEffect(0.62 + 1.32 * (1 - pow(1 - p, 2)))
            .opacity(progress > 0 ? strength * min(p * 9, 1) * pow(1 - p, 1.4) : 0)
    }

    private func drawParticles(in context: GraphicsContext, size: CGSize, time: Double) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let warm = appearance == .dark ? Color(red: 1, green: 0.78, blue: 0.43) : Color(red: 0.77, green: 0.41, blue: 0.09)
        let colors: [Color] = [blue, Color.accentColor, Color(red: 0.31, green: 0.67, blue: 0.92), warm]
        // Back, middle, and front planes. The fixed spread also makes frozen frames reproducible.
        for layer in 0..<3 {
            let lifetime = 1.32 + Double(layer) * 0.28
            for index in 0..<14 {
                let delay = 0.05 + Double(layer) * 0.09 + Double(index % 4) * 0.025
                let p = (time - delay) / lifetime
                guard p > 0, p < 1 else { continue }
                let angle = Double(index) * (.pi / 7) + Double(layer) * 0.41
                let reach = min(size.width * 0.36, CGFloat(46 + layer * 13 + (index * 7) % 22))
                let radius = 23 + reach * (1 - pow(1 - p, 2.3))
                let x = center.x + cos(angle) * radius
                let y = center.y + sin(angle) * radius * 0.44 + 13 * p * p - 6 * p
                var particle = context
                particle.translateBy(x: x, y: y)
                particle.rotate(by: .radians(angle * 0.2 + p * (index.isMultiple(of: 2) ? 1 : -1)))
                particle.opacity = (0.47 + 0.22 * Double(layer)) * min(p * 12, 1) * pow(1 - p, 0.85)
                if layer == 0 { particle.addFilter(.blur(radius: 0.65)) }
                let r = CGFloat(2 + layer) + CGFloat(index % 3) * 0.5
                particle.fill(particleShape(index % 3, radius: r), with: .color(colors[(index + layer) % colors.count]))
            }
        }
    }

    private func particleShape(_ kind: Int, radius r: CGFloat) -> Path {
        switch kind {
        case 0:
            return Path { path in
                path.move(to: CGPoint(x: 0, y: r))
                path.addCurve(to: CGPoint(x: 0, y: -r * 0.5), control1: CGPoint(x: -2 * r, y: -0.2 * r), control2: CGPoint(x: -0.8 * r, y: -1.6 * r))
                path.addCurve(to: CGPoint(x: 0, y: r), control1: CGPoint(x: 0.8 * r, y: -1.6 * r), control2: CGPoint(x: 2 * r, y: -0.2 * r))
                path.closeSubpath()
            }
        case 1:
            return Path { path in
                for index in 0..<8 {
                    let angle = Double(index) * .pi / 4
                    let distance = index.isMultiple(of: 2) ? r * 1.3 : r * 0.37
                    let point = CGPoint(x: cos(angle) * distance, y: sin(angle) * distance)
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
            }
        default:
            return Path(ellipseIn: CGRect(x: -r * 0.6, y: -r * 0.4, width: r * 1.2, height: r * 0.8))
        }
    }
}