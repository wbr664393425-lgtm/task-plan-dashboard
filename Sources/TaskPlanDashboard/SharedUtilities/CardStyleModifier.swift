import SwiftUI

struct CardStyleModifier: ViewModifier {
    var cornerRadius: CGFloat = 10
    var borderColor: Color = Color.blue.opacity(0.08)
    var shadowRadius: CGFloat = 6
    var shadowOpacity: Double = 0.04

    func body(content: Content) -> some View {
        content
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(borderColor, lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(shadowOpacity), radius: shadowRadius, x: 0, y: 2)
    }
}

extension View {
    func cardStyle(
        cornerRadius: CGFloat = 10,
        borderColor: Color = Color.blue.opacity(0.08),
        shadowRadius: CGFloat = 6,
        shadowOpacity: Double = 0.04
    ) -> some View {
        modifier(CardStyleModifier(
            cornerRadius: cornerRadius,
            borderColor: borderColor,
            shadowRadius: shadowRadius,
            shadowOpacity: shadowOpacity
        ))
    }
}
