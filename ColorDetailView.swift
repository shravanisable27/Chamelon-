import SwiftUI
import AVFoundation

struct ColorDetailView: View {
    let data: ColorEmotionData
    @Environment(\.dismiss) var dismiss
    @State private var emojiScale: CGFloat = 0.5
    @State private var cardOffset: CGFloat = 60
    @State private var cardOpacity: Double = 0
    @State private var isSpeaking = false
    private let synthesizer = AVSpeechSynthesizer()
    var relatedItems: [QuizItem] {
        QuizData.correctAnswers[data.colorName] ?? []
    }
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {

                ZStack(alignment: .top) {
                    Color(data.uiColor)
                    RadialGradient(
                        colors: [.white.opacity(0.28), .clear],
                        center: .init(x: 0.3, y: 0.2),
                        startRadius: 10, endRadius: 220
                    )
                    VStack(spacing: 0) {

                        HStack {

                            Button(action: speakFact) {
                                ZStack {
                                    Circle()
                                        .fill(.ultraThinMaterial)
                                        .frame(width: 40, height: 40)
                                        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
                                    Image(systemName: isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                        .scaleEffect(isSpeaking ? 1.15 : 1.0)
                                        .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: isSpeaking)
                                }
                            }
                            Spacer()
                            Button(action: { dismiss() }) {
                                ZStack {
                                    Circle()
                                        .fill(.ultraThinMaterial)
                                        .frame(width: 40, height: 40)
                                        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 2)
                                    Image(systemName: "xmark")
                                        .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                                }
                            }
                        }
                        .padding(.top, 56).padding(.horizontal, 24)
                        Spacer()
                        Text(data.emoji)
                            .font(.system(size: 110))
                            .scaleEffect(emojiScale)
                            .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 8)
                            .padding(.bottom, 10)
                        Text(data.colorName)
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundColor(nameTextColor)
                            .shadow(color: .black.opacity(0.12), radius: 4, x: 0, y: 2)
                        Text(data.emotion)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(nameTextColor.opacity(0.9))
                            .padding(.horizontal, 18).padding(.vertical, 6)
                            .background(Capsule().fill(.white.opacity(0.22)))
                            .padding(.top, 6)
                            .padding(.bottom, 52)
                    }
                }
                .frame(height: geometry.size.height * 0.56)

                ZStack(alignment: .top) {
                    RoundedRectangle(cornerRadius: 40, style: .continuous)
                        .fill(Color(red: 0.97, green: 0.97, blue: 0.99))
                    VStack(alignment: .leading, spacing: 20) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.black.opacity(0.12))
                            .frame(width: 40, height: 5)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 14)
                        HStack(spacing: 4) {
                            Text("Things that are")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.black.opacity(0.55))
                            Text(data.colorName)
                                .font(.system(size: 17, weight: .black, design: .rounded))
                                .foregroundColor(isLightColor(data.uiColor) ? .black : Color(data.uiColor))
                            Text(":")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundColor(.black.opacity(0.55))
                        }
                        .padding(.horizontal, 24)
                        if relatedItems.isEmpty {
                            Text("Lots of things! ✨")
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .foregroundColor(.secondary).padding(.horizontal, 24)
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 14) {
                                    ForEach(Array(relatedItems.enumerated()), id: \.element.name) { index, item in
                                        EmojiCard(item: item, accentColor: Color(data.uiColor), index: index)
                                    }
                                }
                                .padding(.horizontal, 24).padding(.vertical, 4)
                            }
                        }
                        Button(action: speakFact) {
                            HStack(spacing: 10) {
                                Text("💡").font(.system(size: 20))
                                Text(funFact)
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundColor(.black.opacity(0.78))
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer()
                                Image(systemName: isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(isLightColor(data.uiColor) ? .black.opacity(0.5) : Color(data.uiColor).opacity(0.8))
                            }
                            .padding(.horizontal, 18).padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(.white)
                                    .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
                            )
                        }
                        .padding(.horizontal, 24)
                        Spacer()
                    }
                }
                .offset(y: cardOffset)
                .opacity(cardOpacity)
            }
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.05)) { emojiScale = 1.0 }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.75).delay(0.15)) {
                cardOffset = -40
                cardOpacity = 1.0
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { speakColorName() }
        }
    }

    func speakColorName() {
        let text = "\(data.colorName)! \(data.colorName) feels \(data.emotion)."
        speak(text)
    }
    func speakFact() {
        let text = funFact
        speak(text)
    }
    func speak(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.42
        utterance.pitchMultiplier = 1.1
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        isSpeaking = true
        synthesizer.speak(utterance)
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(text.count) * 0.065 + 1.0) {
            isSpeaking = false
        }
    }
    var nameTextColor: Color {
        isLightColor(data.uiColor) ? Color.black.opacity(0.78) : .white
    }
    func isLightColor(_ color: UIColor) -> Bool {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return ((r * 299) + (g * 587) + (b * 114)) / 1000 > 0.78
    }
    var funFact: String {
        let facts: [String: String] = [
            "Red": "Red is the first color that babies can see!",
            "Dark Red": "Dark red is the color of cherries and cozy fireplaces!",
            "Pink": "Flamingos get their pink color from the food they eat!",
            "Light Pink": "Light pink feels soft, like a fluffy cloud or a piglet!",
            "Orange": "The word orange was named after the fruit — the fruit came first!",
            "Peach": "Peach is a gentle, warm color, like a summer sunrise!",
            "Yellow": "Yellow is the brightest color our eyes can see!",
            "Gold": "Gold is the color of trophies because it's so special and rare!",
            "Cream": "Cream is the color of fresh milk straight from a cow!",
            "Green": "There are more shades of green in nature than any other color!",
            "Bright Green": "Bright green is the color frogs use to hide in the jungle!",
            "Mint": "Mint is a cool, fresh color — just like mint ice cream!",
            "Olive": "Olive green has been used by soldiers for camouflage for years!",
            "Blue": "Blue is the world's most popular favorite color!",
            "Sky Blue": "The sky looks blue because of how sunlight bounces around!",
            "Dark Blue": "The deep ocean is so dark blue it almost looks black!",
            "Teal": "Peacocks have beautiful teal feathers to impress their friends!",
            "Purple": "Purple used to be so rare and expensive, only kings wore it!",
            "Lavender": "Lavender flowers make one of the most calming smells in the world!",
            "Violet": "Violet is the last color you can see in a rainbow!",
            "Brown": "Chocolate, teddy bears, and wood — brown is the coziest color!",
            "Grey": "Elephants and wolves are grey — two of nature's wisest animals!",
            "White": "White light contains ALL the colors of the rainbow inside it!",
            "Black": "Black absorbs all light — that's why black clothes feel warm in the sun!",
        ]
        return facts[data.colorName] ?? "\(data.colorName) is a wonderful and magical color!"
    }
}
struct EmojiCard: View {
    let item: QuizItem
    let accentColor: Color
    let index: Int
    @State private var appeared = false
    var body: some View {
        VStack(spacing: 10) {
            Text(item.emoji).font(.system(size: 50))
            Text(item.name)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(.black.opacity(0.75))
                .multilineTextAlignment(.center).lineLimit(2)
        }
        .frame(width: 115, height: 135)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white)
                .shadow(color: accentColor.opacity(0.15), radius: 8, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(accentColor.opacity(0.2), lineWidth: 1.5)
        )
        .scaleEffect(appeared ? 1.0 : 0.7).opacity(appeared ? 1.0 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65).delay(Double(index) * 0.07)) {
                appeared = true
            }
        }
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

