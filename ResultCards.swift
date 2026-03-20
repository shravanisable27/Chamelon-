import SwiftUI

struct KidModeCard: View {
    let data: ColorEmotionData
    var onQuiz: () -> Void
    var onSpeak: () -> Void

    @State private var bounce: Bool = false

    var body: some View {
        VStack(spacing: 4) {

            ZStack(alignment: .bottom) {
                Image(systemName: "cloud.fill")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)

                VStack(spacing: 2) {

                    Text(data.emoji)
                        .font(.system(size: 30))
                        .scaleEffect(bounce ? 1.2 : 1.0)
                        .animation(
                            .spring(response: 0.3, dampingFraction: 0.45),
                            value: bounce
                        )

                    Text(data.colorName)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)

                    Text(data.emotion)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(emotionColor)
                        .lineLimit(1)
                }
                .padding(.bottom, 16)
                .padding(.horizontal, 12)
            }
            .frame(width: 140, height: 100)
            .onChange(of: data.colorName) { _ in
                bounce = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    bounce = false
                }
            }

            HStack(spacing: 8) {

                Button(action: onSpeak) {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(Color(red: 0.2, green: 0.55, blue: 1.0))
                                .shadow(
                                    color: Color(red: 0.2, green: 0.5, blue: 1.0).opacity(0.4),
                                    radius: 6, x: 0, y: 3
                                )
                        )
                }
                .buttonStyle(BounceButtonStyle())

                Button(action: onQuiz) {
                    HStack(spacing: 4) {
                        Text("\u{2B50}")
                            .font(.system(size: 13))
                        Text("Quiz!")
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 1.0, green: 0.5, blue: 0.1),
                                        Color(red: 1.0, green: 0.25, blue: 0.5)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: .orange.opacity(0.4), radius: 6, x: 0, y: 3)
                    )
                }
                .buttonStyle(BounceButtonStyle())
            }
        }
        .transition(.scale.combined(with: .opacity))
    }

    var emotionColor: Color {
        let ui = data.uiColor
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return Color(
            red:   Double(max(r - 0.25, 0.1)),
            green: Double(max(g - 0.25, 0.1)),
            blue:  Double(max(b - 0.25, 0.1))
        )
    }
}
