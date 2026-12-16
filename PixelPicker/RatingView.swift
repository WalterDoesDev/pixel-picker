import SwiftUI

enum RatingKind {
    case heat, speed

    var title: String {
        switch self {
        case .heat: "Heat"
        case .speed: "Speed"
        }
    }

    /// The word shown next to the dots, so the rating never depends on color alone.
    func word(for value: Int) -> String {
        let words = switch self {
        case .heat: ["Cool", "Mild", "Warm", "Hot", "Very hot"]
        case .speed: ["Slowest", "Slow", "Good", "Fast", "Fastest"]
        }
        return words[RatingKind.clamp(value) - 1]
    }

    /// Heat: 1–2 green, 3 orange, 4–5 red. Speed: the accent color.
    func style(for value: Int) -> AnyShapeStyle {
        switch self {
        case .heat:
            switch RatingKind.clamp(value) {
            case 1...2: AnyShapeStyle(.green)
            case 3: AnyShapeStyle(.orange)
            default: AnyShapeStyle(.red)
            }
        case .speed:
            AnyShapeStyle(.tint)
        }
    }

    static func clamp(_ value: Int) -> Int { min(max(value, 1), 5) }
}

/// Five dots plus a word, e.g. ●●●○○ Warm.
struct RatingView: View {
    let kind: RatingKind
    let value: Int
    var large = false

    @ScaledMetric(relativeTo: .body) private var smallDot: CGFloat = 8
    @ScaledMetric(relativeTo: .title3) private var largeDot: CGFloat = 12

    var body: some View {
        let size = large ? largeDot : smallDot
        let filled = RatingKind.clamp(value)

        HStack(spacing: size * 0.8) {
            HStack(spacing: size * 0.4) {
                ForEach(1...5, id: \.self) { index in
                    Circle()
                        .fill(index <= filled ? kind.style(for: value) : AnyShapeStyle(.quaternary))
                        .frame(width: size, height: size)
                }
            }
            Text(kind.word(for: value))
                .lineLimit(1)
                .fixedSize()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(kind.title)
        .accessibilityValue("\(kind.word(for: value)), \(filled) of 5")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 8) {
        ForEach(1...5, id: \.self) { value in
            HStack(spacing: 24) {
                RatingView(kind: .heat, value: value)
                RatingView(kind: .speed, value: value, large: true)
            }
        }
    }
    .padding()
}
