import SwiftUI

struct MatchPair: Identifiable {
    let id = UUID()
    let emoji: String
    let colorName: String
}

struct MatchItGameView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isPad: Bool { sizeClass == .regular }

    @State private var pairs: [MatchPair] = []
    @State private var selectedEmojiIndex: Int? = nil
    @State private var shuffledNames: [String] = []
    @State private var matchedIDs: Set<UUID> = []
    @State private var wrongFlash: Int? = nil
    @State private var wrongEmojiFlash: Int? = nil
    @State private var score: Int = 0
    @State private var showCelebration = false
    @State private var round: Int = 1
    @State private var recentEmojis: Set<String> = []


    let allPossible: [(emoji: String, color: String)] = [
        // Red
        ("🍓", "Red"), ("🍅", "Red"), ("🚒", "Red"), ("🌹", "Red"), ("🎈", "Red"),
        // Dark Red
        ("🍒", "Dark Red"), ("🍷", "Dark Red"),
        // Pink
        ("🌸", "Pink"), ("🐷", "Pink"), ("🩰", "Pink"), ("🌷", "Pink"), ("🍬", "Pink"),
        // Light Pink
        ("🩷", "Light Pink"), ("🌺", "Light Pink"),
        // Orange
        ("🎃", "Orange"), ("🦊", "Orange"), ("🍊", "Orange"), ("🥕", "Orange"), ("🏀", "Orange"),
        // Peach
        ("🍑", "Peach"), ("🌅", "Peach"), ("🧡", "Peach"),
        // Yellow
        ("🍋", "Yellow"), ("☀️", "Yellow"), ("🌻", "Yellow"), ("🐝", "Yellow"), ("🌽", "Yellow"), ("🍌", "Yellow"),
        // Gold
        ("⭐️", "Gold"), ("🏆", "Gold"), ("👑", "Gold"), ("🥇", "Gold"),
        // Cream
        ("🥛", "Cream"), ("🧁", "Cream"), ("🍦", "Cream"),
        // Green
        ("🌿", "Green"), ("🥦", "Green"), ("🌳", "Green"), ("🐢", "Green"), ("🥒", "Green"),
        // Bright Green
        ("🐸", "Bright Green"), ("🥝", "Bright Green"), ("🦜", "Bright Green"), ("🍏", "Bright Green"),
        // Mint
        ("🌱", "Mint"), ("🍵", "Mint"),
        // Olive
        ("🫒", "Olive"), ("🌾", "Olive"), ("🦎", "Olive"),
        // Blue
        ("🌊", "Blue"), ("🐬", "Blue"), ("💧", "Blue"), ("🫐", "Blue"), ("🧢", "Blue"),
        // Sky Blue
        ("✈️", "Sky Blue"), ("🪁", "Sky Blue"), ("🐦", "Sky Blue"),
        // Dark Blue
        ("🐋", "Dark Blue"), ("🌙", "Dark Blue"), ("💙", "Dark Blue"),
        // Teal
        ("🦚", "Teal"), ("🧊", "Teal"), ("🩵", "Teal"),
        // Purple
        ("🍇", "Purple"), ("🔮", "Purple"), ("🦄", "Purple"),
        // Lavender
        ("🪻", "Lavender"), ("💜", "Lavender"),
        // Violet
        ("🎆", "Violet"), ("🟣", "Violet"),
        // Brown
        ("🍫", "Brown"), ("🐻", "Brown"), ("🧱", "Brown"), ("🌰", "Brown"), ("☕️", "Brown"), ("🪵", "Brown"),
        // Grey
        ("🐘", "Grey"), ("🐺", "Grey"), ("🌫️", "Grey"),
        // White
        ("❄️", "White"), ("🐑", "White"), ("🐇", "White"), ("🕊️", "White"),
        // Black
        ("🌑", "Black"), ("🦇", "Black"), ("🐧", "Black"), ("🖤", "Black"),
    ]

    private var cellSize: CGFloat   { isPad ? 96 : 70 }
    private var cellFont: CGFloat   { isPad ? 52 : 36 }
    private var cellSpacing: CGFloat { isPad ? 16 : 10 }
    private var nameFontSize: CGFloat { isPad ? 19 : 14 }
    private var emojiColWidth: CGFloat { cellSize + (isPad ? 16 : 8) }
    private var connectorWidth: CGFloat { isPad ? 64 : 40 }
    private var hPad: CGFloat { isPad ? 32 : 16 }

    var body: some View {
        GeometryReader { geo in
            let contentWidth: CGFloat = isPad
                ? min(geo.size.width * 0.62, 600)
                : (geo.size.width - hPad * 2)

            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.12, green: 0.08, blue: 0.28),
                             Color(red: 0.22, green: 0.14, blue: 0.48)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ForEach(0..<8, id: \.self) { i in
                    let emojis = ["⭐️", "✨", "🌟"]
                    let positions: [(CGFloat, CGFloat)] = [
                        (30, 80), (70, 200), (140, 100), (200, 55),
                        (260, 190), (320, 110), (60, 580), (300, 560)
                    ]
                    Text(emojis[i % 3])
                        .font(.system(size: [12, 18, 22][i % 3]))
                        .opacity(0.14)
                        .position(x: positions[i].0, y: positions[i].1)
                }

                VStack(spacing: 0) {
                    gameHeader

                    scoreBar
                        .padding(.horizontal, hPad)
                        .padding(.top, isPad ? 12 : 8)

                    Text(selectedEmojiIndex == nil
                         ? "Tap an emoji to start! 👇"
                         : "Now tap its color! 🎯")
                        .font(.system(size: isPad ? 18 : 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                        .padding(.vertical, isPad ? 14 : 10)
                        .animation(.easeInOut(duration: 0.2), value: selectedEmojiIndex)


                    HStack(alignment: .center, spacing: 0) {
                        VStack(spacing: cellSpacing) {
                            ForEach(Array(pairs.enumerated()), id: \.element.id) { index, pair in
                                EmojiMatchCell(
                                    emoji: pair.emoji,
                                    isSelected: selectedEmojiIndex == index,
                                    isMatched: matchedIDs.contains(pair.id),
                                    isWrongFlash: wrongEmojiFlash == index,
                                    cellSize: cellSize,
                                    fontSize: cellFont
                                ) {
                                    guard !matchedIDs.contains(pair.id) else { return }
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                                        selectedEmojiIndex = (selectedEmojiIndex == index) ? nil : index
                                    }
                                }
                            }
                        }
                        .frame(width: emojiColWidth)

                        VStack(spacing: cellSpacing) {
                            ForEach(0..<pairs.count, id: \.self) { idx in
                                let isMatched = matchedIDs.contains(pairs[idx].id)
                                Rectangle()
                                    .fill(isMatched
                                          ? Color(red: 0.3, green: 0.9, blue: 0.5)
                                          : Color.white.opacity(0.15))
                                    .frame(
                                        width: isMatched
                                            ? (isPad ? 48 : 30)
                                            : (isPad ? 32 : 18),
                                        height: 2
                                    )
                                    .frame(height: cellSize)
                                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: isMatched)
                            }
                        }
                        .frame(width: connectorWidth)

                        VStack(spacing: cellSpacing) {
                            ForEach(Array(shuffledNames.enumerated()), id: \.offset) { index, name in
                                let pairedPair = pairs.first(where: { $0.colorName == name })
                                let isMatched = pairedPair.map { matchedIDs.contains($0.id) } ?? false
                                ColorNameCell(
                                    colorName: name,
                                    isMatched: isMatched,
                                    isWrongFlash: wrongFlash == index,
                                    cellSize: cellSize,
                                    fontSize: nameFontSize
                                ) {
                                    guard !isMatched, let selectedIdx = selectedEmojiIndex else { return }
                                    let selectedPair = pairs[selectedIdx]
                                    if selectedPair.colorName == name {
                                        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                            matchedIDs.insert(selectedPair.id)
                                            score += 10
                                            selectedEmojiIndex = nil
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                            if matchedIDs.count == pairs.count {
                                                withAnimation { showCelebration = true }
                                            }
                                        }
                                    } else {
                                        withAnimation { wrongFlash = index; wrongEmojiFlash = selectedIdx }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                                            withAnimation {
                                                wrongFlash = nil
                                                wrongEmojiFlash = nil
                                                selectedEmojiIndex = nil
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }

                    .frame(width: contentWidth)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)

                    Spacer()
                }

                if showCelebration {
                    CelebrationOverlay(score: score, round: round) {
                        round += 1
                        startNewRound()
                    } onExit: {
                        saveScore()
                        dismiss()
                    }
                }
            }
        }
        .onAppear { startNewRound() }
    }


    func startNewRound() {

        var byColor: [String: [(emoji: String, color: String)]] = [:]
        for item in allPossible {
            guard !recentEmojis.contains(item.emoji) else { continue }
            byColor[item.color, default: []].append(item)
        }

        if byColor.keys.count < 5 {
            byColor = [:]
            for item in allPossible {
                byColor[item.color, default: []].append(item)
            }
        }

        let chosen = Array(byColor.keys).shuffled().prefix(5)
        let selected: [(emoji: String, color: String)] = chosen.compactMap { color in
            byColor[color]?.randomElement()
        }

        let newPairs = selected.map { MatchPair(emoji: $0.emoji, colorName: $0.color) }
        let newNames = newPairs.map(\.colorName).shuffled()

        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            showCelebration = false
            matchedIDs = []
            selectedEmojiIndex = nil
        }
        pairs = newPairs
        shuffledNames = newNames
        recentEmojis = Set(selected.map(\.emoji))
    }

    func saveScore() {
        let existing = UserDefaults.standard.integer(forKey: "huezoo_total_score")
        UserDefaults.standard.set(existing + score, forKey: "huezoo_total_score")
    }


    var gameHeader: some View {
        HStack {
            Button(action: { saveScore(); dismiss() }) {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.15))
                        .frame(width: isPad ? 48 : 38, height: isPad ? 48 : 38)
                    Image(systemName: "xmark")
                        .font(.system(size: isPad ? 17 : 14, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                Text("Match It! 🧩")
                    .font(.system(size: isPad ? 26 : 20, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("Round \(round)")
                    .font(.system(size: isPad ? 14 : 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(.white.opacity(0.15))
                    .frame(width: isPad ? 48 : 38, height: isPad ? 48 : 38)
                Text("\(matchedIDs.count)/\(pairs.count)")
                    .font(.system(size: isPad ? 15 : 12, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.safeAreaInsets.top ?? 44)
        .padding(.bottom, 4)
    }

    var scoreBar: some View {
        HStack {
            HStack(spacing: 6) {
                Text("⭐️").font(.system(size: 16))
                Text("Score: \(score)")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundColor(.white)
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(Capsule().fill(.white.opacity(0.15)))

            Spacer()

            HStack(spacing: 6) {
                ForEach(0..<pairs.count, id: \.self) { i in
                    let matched = i < pairs.count && matchedIDs.contains(pairs[i].id)
                    Circle()
                        .fill(matched
                              ? Color(red: 0.3, green: 0.9, blue: 0.5)
                              : Color.white.opacity(0.25))
                        .frame(width: 10, height: 10)
                        .scaleEffect(matched ? 1.2 : 1.0)
                        .animation(.spring(response: 0.3), value: matched)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(Capsule().fill(.white.opacity(0.15)))
        }
    }
}


struct EmojiMatchCell: View {
    let emoji: String
    let isSelected: Bool
    let isMatched: Bool
    let isWrongFlash: Bool
    var cellSize: CGFloat = 70
    var fontSize: CGFloat = 36
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(emoji)
                .font(.system(size: fontSize))
                .frame(width: cellSize, height: cellSize)
                .background(
                    RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous)
                        .fill(bgColor)
                        .shadow(color: shadowColor, radius: isSelected ? 12 : 4, x: 0, y: 3)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous)
                        .stroke(borderColor, lineWidth: isSelected ? 2.5 : 1)
                )
                .scaleEffect(isSelected ? 1.1 : (isMatched ? 0.95 : 1.0))
                .opacity(isMatched ? 0.55 : 1.0)
                .animation(.spring(response: 0.35, dampingFraction: 0.6), value: isSelected)
        }
        .buttonStyle(BounceButtonStyle())
        .disabled(isMatched)
    }

    var bgColor: Color {
        if isMatched    { return Color(red: 0.2, green: 0.7, blue: 0.4).opacity(0.3) }
        if isWrongFlash { return Color.red.opacity(0.35) }
        if isSelected   { return Color.white.opacity(0.25) }
        return Color.white.opacity(0.1)
    }
    var borderColor: Color {
        if isMatched    { return Color(red: 0.3, green: 0.9, blue: 0.5) }
        if isWrongFlash { return Color.red }
        if isSelected   { return Color.white }
        return Color.white.opacity(0.2)
    }
    var shadowColor: Color { isSelected ? Color.white.opacity(0.3) : .clear }
}


struct ColorNameCell: View {
    let colorName: String
    let isMatched: Bool
    let isWrongFlash: Bool
    var cellSize: CGFloat = 70
    var fontSize: CGFloat = 14
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(colorName)
                .font(.system(size: fontSize, weight: .black, design: .rounded))
                .foregroundColor(textColor)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: cellSize)
                .background(
                    RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous)
                        .fill(bgColor)
                        .shadow(color: Color.black.opacity(0.15), radius: 4, x: 0, y: 2)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: cellSize * 0.26, style: .continuous)
                        .stroke(borderColor, lineWidth: 1.5)
                )
                .scaleEffect(isWrongFlash ? 0.96 : (isMatched ? 0.95 : 1.0))
                .opacity(isMatched ? 0.55 : 1.0)
                .animation(.spring(response: 0.35, dampingFraction: 0.6), value: isMatched)
        }
        .buttonStyle(BounceButtonStyle())
        .disabled(isMatched)
    }

    var bgColor: Color {
        if isMatched    { return Color(red: 0.2, green: 0.7, blue: 0.4).opacity(0.3) }
        if isWrongFlash { return Color.red.opacity(0.3) }
        return Color.white.opacity(0.1)
    }
    var borderColor: Color {
        if isMatched    { return Color(red: 0.3, green: 0.9, blue: 0.5) }
        if isWrongFlash { return Color.red }
        return Color.white.opacity(0.2)
    }
    var textColor: Color {
        if isMatched    { return Color(red: 0.3, green: 0.95, blue: 0.55) }
        if isWrongFlash { return Color(red: 1.0, green: 0.4, blue: 0.4) }
        return .white
    }
}


struct CelebrationOverlay: View {
    let score: Int
    let round: Int
    let onNextRound: () -> Void
    let onExit: () -> Void
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 20) {
                Text("🎉").font(.system(size: 80))
                Text("Amazing!")
                    .font(.system(size: 36, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                Text("You matched them all!")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                Text("⭐️ \(score) Points")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 1.0, green: 0.85, blue: 0.2))
                HStack(spacing: 14) {
                    Button(action: onExit) {
                        Text("Exit")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.horizontal, 24).padding(.vertical, 14)
                            .background(Capsule().fill(.white.opacity(0.2)))
                    }
                    Button(action: onNextRound) {
                        HStack(spacing: 6) {
                            Text("Next Round!")
                            Image(systemName: "arrow.right")
                        }
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.7))
                        .padding(.horizontal, 24).padding(.vertical, 14)
                        .background(Capsule().fill(.white))
                        .shadow(color: .white.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(BounceButtonStyle())
                }
            }
            .padding(36)
            .background(
                RoundedRectangle(cornerRadius: 36, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.18, green: 0.12, blue: 0.42),
                                 Color(red: 0.28, green: 0.18, blue: 0.55)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)
            )
            .padding(.horizontal, 32)
            .scaleEffect(scale).opacity(opacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) {
                scale = 1.0; opacity = 1.0
            }
        }
    }
}
