import SwiftUI

struct SentenceView: View {
    static let maxWidth: CGFloat = 640

    let sentence: String
    let color: PromptColor

    var body: some View {
        Text(sentence)
            .font(.system(size: 24, weight: .bold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 28)
            .padding(.vertical, 16)
            .background(Color(color), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

extension Color {
    init(_ color: PromptColor) {
        self.init(.sRGB, red: color.rgb.red, green: color.rgb.green, blue: color.rgb.blue)
    }
}
