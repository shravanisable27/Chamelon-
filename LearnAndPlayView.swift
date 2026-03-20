import SwiftUI

struct ScrollOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct LearnAndPlayView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    private var isPad: Bool { sizeClass == .regular }
    
    @State private var selectedColor: ColorEmotionData? = nil
    @State private var showMatchIt = false
    @State private var showStoryColor = false
    @State private var animateIn = false
    @State private var scrollOffset: CGFloat = 0

    var columns: [GridItem] {
        let count = isPad ? 4 : 3
        return Array(repeating: GridItem(.flexible(), spacing: isPad ? 20 : 16), count: count)
    }
    
    var totalScore: Int {
        UserDefaults.standard.integer(forKey: "huezoo_total_score")
    }

    private var titleCollapseFraction: CGFloat {
        let threshold: CGFloat = 55
        let clamped = min(max(-scrollOffset, 0), threshold)
        return clamped / threshold
    }
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.95, green: 0.97, blue: 1.0), Color(red: 0.87, green: 0.96, blue: 0.93)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            Circle().fill(Color(red: 1.0, green: 0.88, blue: 0.55).opacity(0.30))
                .frame(width: 200, height: 200).offset(x: -120, y: -340).blur(radius: 30)
            Circle().fill(Color(red: 0.55, green: 0.88, blue: 0.78).opacity(0.35))
                .frame(width: 160, height: 160).offset(x: 130, y: -280).blur(radius: 25)
            Circle().fill(Color(red: 0.85, green: 0.72, blue: 1.0).opacity(0.25))
                .frame(width: 180, height: 180).offset(x: 140, y: 300).blur(radius: 35)
            
            VStack(spacing: 0) {
                navBar
                
                ScrollView(showsIndicators: false) {
                    GeometryReader { geo in
                        Color.clear
                            .preference(
                                key: ScrollOffsetKey.self,
                                value: geo.frame(in: .named("learnScroll")).minY
                            )
                    }
                    .frame(height: 0)
                    
                    VStack(spacing: isPad ? 36 : 28) {

                        ScoreBanner(score: totalScore, isPad: isPad)
                            .padding(.horizontal, isPad ? 0 : 20)
                            .frame(maxWidth: isPad ? 700 : .infinity)
                            .padding(.top, 4)
                            .offset(y: animateIn ? 0 : -20)
                            .opacity(animateIn ? 1 : 0)
                            .animation(.spring(response: 0.55, dampingFraction: 0.7).delay(0.05), value: animateIn)

                        VStack(alignment: isPad ? .center : .leading, spacing: isPad ? 20 : 16) {
                            SectionHeader(icon: "🎮", title: "Let's Play!", color: Color(red: 0.5, green: 0.25, blue: 0.95), isPad: isPad)
                                .padding(.horizontal, isPad ? 0 : 20)
                                .offset(y: animateIn ? 0 : 20).opacity(animateIn ? 1 : 0)
                                .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.12), value: animateIn)
                            
                            HStack(spacing: isPad ? 20 : 14) {
                                PlayGameCard(
                                    title: "Match It!",
                                    subtitle: "Match emojis to color!",
                                    emoji: "🧩",
                                    gradient: [Color(red: 0.18, green: 0.58, blue: 1.0), Color(red: 0.42, green: 0.28, blue: 0.95)],
                                    tag: "Memory",
                                    isPad: isPad
                                ) { showMatchIt = true }
                                    .offset(y: animateIn ? 0 : 30).opacity(animateIn ? 1 : 0)
                                    .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.18), value: animateIn)
                                
                                PlayGameCard(
                                    title: "Story Color",
                                    subtitle: "Color scenes!",
                                    emoji: "📖",
                                    gradient: [Color(red: 1.0, green: 0.55, blue: 0.15), Color(red: 1.0, green: 0.25, blue: 0.5)],
                                    tag: "Story",
                                    isPad: isPad
                                ) { showStoryColor = true }
                                    .offset(y: animateIn ? 0 : 30).opacity(animateIn ? 1 : 0)
                                    .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.24), value: animateIn)
                            }
                            .padding(.horizontal, isPad ? 0 : 20)
                            .frame(maxWidth: isPad ? 700 : .infinity)
                        }
                        .frame(maxWidth: .infinity, alignment: isPad ? .center : .leading)

                        HStack(spacing: 0) {
                            ForEach(0..<30, id: \.self) { _ in
                                Circle().fill(Color.black.opacity(0.07)).frame(width: 4, height: 4)
                                Spacer()
                            }
                        }.padding(.horizontal, 24)

                        VStack(alignment: isPad ? .center : .leading, spacing: isPad ? 20 : 14) {
                            SectionHeader(icon: "🎨", title: "My Color Palette", color: Color(red: 0.85, green: 0.35, blue: 0.1), isPad: isPad)
                                .padding(.horizontal, isPad ? 0 : 20)
                                .offset(y: animateIn ? 0 : 20).opacity(animateIn ? 1 : 0)
                                .animation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.32), value: animateIn)
                            
                            LazyVGrid(columns: columns, spacing: isPad ? 24 : 18) {
                                ForEach(Array(ColorIntelligence.knownColors.enumerated()), id: \.element.id) { index, colorData in
                                    PaintBlobView(data: colorData, isPad: isPad)
                                        .onTapGesture { selectedColor = colorData }
                                        .offset(y: animateIn ? 0 : 20).opacity(animateIn ? 1 : 0)
                                        .animation(
                                            .spring(response: 0.5, dampingFraction: 0.7)
                                            .delay(0.42 + Double(index) * 0.03),
                                            value: animateIn
                                        )
                                }
                            }
                            .padding(.horizontal, isPad ? 0 : 20)
                            .frame(maxWidth: isPad ? 760 : .infinity)
                            .padding(.bottom, 30)
                        }
                        .frame(maxWidth: .infinity, alignment: isPad ? .center : .leading)
                    }
                    .padding(.top, 16)
                    .padding(.horizontal, isPad ? 40 : 0)
                }
                .coordinateSpace(name: "learnScroll")
                .onPreferenceChange(ScrollOffsetKey.self) { value in
                    scrollOffset = value
                }
            }
        }
        .onAppear { withAnimation { animateIn = true } }
        .sheet(item: $selectedColor) { colorData in
            ColorDetailView(data: colorData)
        }
        .fullScreenCover(isPresented: $showMatchIt) {
            MatchItGameView()
        }
        .fullScreenCover(isPresented: $showStoryColor) {
            StoryColorGameView()
        }
        .navigationBarHidden(true)
    }
    
    var navBar: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack(spacing: 12) {
                Button(action: { dismiss() }) {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .frame(width: isPad ? 44 : 36, height: isPad ? 44 : 36)
                            .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 2)
                        Image(systemName: "chevron.left")
                            .font(.system(size: isPad ? 17 : 14, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                }
                
                if titleCollapseFraction > 0.5 {
                    Text("Play & Learn")
                        .font(.system(size: isPad ? 20 : 17, weight: .bold, design: .rounded))
                        .foregroundColor(.black)
                        .transition(.opacity.combined(with: .move(edge: .leading)))
                }
                
                Spacer()
            }
            .padding(.top, isPad ? 20 : 16)
            .animation(.easeInOut(duration: 0.22), value: titleCollapseFraction > 0.5)
            
            VStack(alignment: .leading, spacing: 3) {
                Text("Play & Learn")
                    .font(.system(size: isPad ? 34 : 28, weight: .black, design: .rounded))
                    .foregroundColor(.black)
                
                Text("Games · Colors · Fun!")
                    .font(.system(size: isPad ? 16 : 13, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(red: 0.45, green: 0.55, blue: 0.60))
            }
            .padding(.top, isPad ? 10 : 6)

            .opacity(max(0, 1.0 - titleCollapseFraction * 2))
            .frame(maxHeight: titleCollapseFraction >= 1 ? 0 : (isPad ? 80 : 52))
            .clipped()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, isPad ? 32 : 20)
        .padding(.bottom, isPad ? 10 : 8)
    }
}
    
struct ScoreBanner: View {
    let score: Int
    var isPad: Bool = false
    @State private var sparkle = false
    var body: some View {
        HStack(spacing: isPad ? 20 : 14) {
            ZStack {
                Circle()
                    .fill(LinearGradient(
                        colors: [Color(red: 1.0, green: 0.78, blue: 0.1), Color(red: 1.0, green: 0.55, blue: 0.0)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ))
                    .frame(width: isPad ? 68 : 48, height: isPad ? 68 : 48)
                    .shadow(color: Color(red: 1.0, green: 0.6, blue: 0.0).opacity(0.35), radius: 8, x: 0, y: 3)
                Text("⭐️")
                    .font(.system(size: isPad ? 34 : 24))
                    .scaleEffect(sparkle ? 1.2 : 1.0)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Total Score")
                    .font(.system(size: isPad ? 16 : 12, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.4, blue: 0.2))
                Text("\(score) pts")
                    .font(.system(size: isPad ? 34 : 24, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 0.35, green: 0.22, blue: 0.0))
            }
            Spacer()
            VStack(spacing: 2) {
                Text(rankEmoji)
                    .font(.system(size: isPad ? 32 : 22))
                Text(rankLabel)
                    .font(.system(size: isPad ? 13 : 10, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 0.5, green: 0.35, blue: 0.1))
            }
            .padding(.horizontal, isPad ? 20 : 14)
            .padding(.vertical, isPad ? 12 : 8)
            .background(
                RoundedRectangle(cornerRadius: isPad ? 18 : 14, style: .continuous)
                    .fill(Color(red: 1.0, green: 0.92, blue: 0.72))
            )
        }
        .padding(.horizontal, isPad ? 24 : 18)
        .padding(.vertical, isPad ? 18 : 14)
        .background(
            RoundedRectangle(cornerRadius: isPad ? 28 : 22, style: .continuous)
                .fill(.white.opacity(0.85))
                .shadow(color: Color(red: 1.0, green: 0.7, blue: 0.0).opacity(0.12), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: isPad ? 28 : 22, style: .continuous)
                .stroke(Color(red: 1.0, green: 0.82, blue: 0.3).opacity(0.5), lineWidth: 1.5)
        )
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                sparkle = true
            }
        }
    }
    var rankEmoji: String {
        switch score {
        case 0..<50: return "🌱"
        case 50..<150: return "🌟"
        case 150..<300: return "🏆"
        default: return "👑"
        }
    }
    var rankLabel: String {
        switch score {
        case 0..<50: return "Beginner"
        case 50..<150: return "Explorer"
        case 150..<300: return "Champion"
        default: return "Legend"
        }
    }
}

struct PaintBlobView: View {
    let data: ColorEmotionData
    var isPad: Bool = false
    @State private var pressed = false
    var patternSymbol: String {
        switch data.colorName.lowercased() {
        case "red":          return "●●"
        case "orange":       return "▲▲"
        case "yellow":       return "★★"
        case "green":        return "◆◆"
        case "blue":         return "■■"
        case "purple":       return "✕✕"
        case "pink":         return "♦♦"
        case "brown":        return "▼▼"
        case "white":        return "○○"
        case "black":        return "◉◉"
        case "grey", "gray": return "▪▪"
        case "teal":         return "⬡⬡"
        default:             return "··"
        }
    }
    private var blobSize: CGFloat { isPad ? 120 : 88 }
    private var emojiSize: CGFloat { isPad ? 42 : 30 }
    private var patternSize: CGFloat { isPad ? 13 : 9 }
    private var nameFontSize: CGFloat { isPad ? 17 : 13 }
    private var cornerRadius: CGFloat { isPad ? 28 : 22 }
    var body: some View {
        VStack(spacing: isPad ? 14 : 10) {
            ZStack {
                Ellipse()
                    .fill(Color(data.uiColor).opacity(0.28))
                    .frame(width: blobSize, height: isPad ? 28 : 20)
                    .offset(y: isPad ? 68 : 50)
                    .blur(radius: 7)
                PaintBlob()
                    .fill(
                        LinearGradient(
                            colors: [Color(data.uiColor).opacity(0.82), Color(data.uiColor)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: blobSize, height: blobSize)
                    .overlay(
                        Ellipse()
                            .fill(.white.opacity(0.30))
                            .frame(width: isPad ? 38 : 28, height: isPad ? 19 : 14)
                            .offset(x: isPad ? -19 : -14, y: isPad ? -25 : -18)
                    )
                    .shadow(color: Color(data.uiColor).opacity(0.42), radius: 10, x: 0, y: 5)
                    .scaleEffect(pressed ? 0.90 : 1.0)
                    .animation(.spring(response: 0.25, dampingFraction: 0.55), value: pressed)
                VStack(spacing: 2) {
                    Text(data.emoji)
                        .font(.system(size: emojiSize))
                    Text(patternSymbol)
                        .font(.system(size: patternSize, weight: .black, design: .monospaced))
                        .foregroundColor(.white.opacity(0.85))
                }
                .offset(y: 2)
            }
            .frame(width: blobSize + 4, height: isPad ? 130 : 96)
            Text(data.colorName)
                .font(.system(size: nameFontSize, weight: .black, design: .rounded))
                .foregroundColor(.black.opacity(0.80))
                .lineLimit(1)
                .minimumScaleFactor(0.80)
                .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, isPad ? 18 : 14)
        .padding(.horizontal, isPad ? 10 : 6)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.white.opacity(0.75))
                .shadow(color: Color(data.uiColor).opacity(0.22), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .stroke(Color(data.uiColor).opacity(0.45), lineWidth: isPad ? 2.5 : 2)
        )
    }
}

struct PaintBlob: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: w * 0.5, y: 0))
        path.addCurve(
            to: CGPoint(x: w, y: h * 0.45),
            control1: CGPoint(x: w * 0.88, y: 0),
            control2: CGPoint(x: w, y: h * 0.18)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.6, y: h),
            control1: CGPoint(x: w, y: h * 0.75),
            control2: CGPoint(x: w * 0.82, y: h)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.1, y: h * 0.85),
            control1: CGPoint(x: w * 0.35, y: h),
            control2: CGPoint(x: w * 0.08, y: h)
        )
        path.addCurve(
            to: CGPoint(x: 0, y: h * 0.3),
            control1: CGPoint(x: w * 0.12, y: h * 0.68),
            control2: CGPoint(x: 0, y: h * 0.5)
        )
        path.addCurve(
            to: CGPoint(x: w * 0.5, y: 0),
            control1: CGPoint(x: 0, y: h * 0.08),
            control2: CGPoint(x: w * 0.18, y: 0)
        )
        path.closeSubpath()
        return path
    }
}

struct SectionHeader: View {
    let icon: String
    let title: String
    let color: Color
    var isPad: Bool = false
    var body: some View {
        HStack(spacing: isPad ? 14 : 10) {
            ZStack {
                RoundedRectangle(cornerRadius: isPad ? 12 : 9, style: .continuous)
                    .fill(color.opacity(0.15))
                    .frame(width: isPad ? 46 : 32, height: isPad ? 46 : 32)
                Text(icon)
                    .font(.system(size: isPad ? 22 : 15))
            }
            Text(title)
                .font(.system(size: isPad ? 28 : 20, weight: .black, design: .rounded))
                .foregroundColor(.black.opacity(0.85))
        }
    }
}

struct PlayGameCard: View {
    let title: String
    let subtitle: String
    let emoji: String
    let gradient: [Color]
    let tag: String
    var isPad: Bool = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    ZStack {
                        Circle().fill(.white.opacity(0.25))
                            .frame(width: isPad ? 68 : 48, height: isPad ? 68 : 48)
                        Text(emoji).font(.system(size: isPad ? 38 : 28))
                    }
                    Spacer()
                    Text(tag)
                        .font(.system(size: isPad ? 14 : 10, weight: .black, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, isPad ? 13 : 9)
                        .padding(.vertical, isPad ? 6 : 4)
                        .background(Capsule().fill(.white.opacity(0.25)))
                }
                .padding(.bottom, isPad ? 14 : 10)
                Text(title)
                    .font(.system(size: isPad ? 26 : 18, weight: .black, design: .rounded)).foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: isPad ? 16 : 12, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85)).lineLimit(2).padding(.top, 3)
                Spacer()
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("Play!").font(.system(size: isPad ? 17 : 13, weight: .black, design: .rounded))
                        Image(systemName: "play.fill").font(.system(size: isPad ? 15 : 11, weight: .bold))
                    }
                    .foregroundColor(gradient.first ?? .blue)
                    .padding(.horizontal, isPad ? 20 : 14)
                    .padding(.vertical, isPad ? 10 : 7)
                    .background(Capsule().fill(.white))
                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                }
            }
            .padding(isPad ? 22 : 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: isPad ? 230 : 165)
            .background(LinearGradient(colors: gradient, startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(RoundedRectangle(cornerRadius: isPad ? 32 : 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: isPad ? 32 : 24, style: .continuous).stroke(.white.opacity(0.2), lineWidth: 1))
            .shadow(color: gradient.first?.opacity(0.4) ?? .clear, radius: isPad ? 18 : 12, x: 0, y: isPad ? 10 : 6)
        }
        .buttonStyle(BounceButtonStyle())
    }
}
