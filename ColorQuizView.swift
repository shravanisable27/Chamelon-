import SwiftUI

struct ColorQuizView: View {
    let data: ColorEmotionData
    var onDismiss: () -> Void
    
    @State private var question: QuizQuestion? = nil
    @State private var selectedEmoji: String? = nil
    @State private var isCorrect: Bool? = nil
    @State private var cardOffset: CGFloat = 400
    @State private var choiceOrder: [Int] = [0, 1, 2]
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { dismissCard() }
            
            VStack(spacing: 0) {
                
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: headerGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    
                    VStack(spacing: 6) {
                        Text("🎯 Quiz Time!")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                        
                        if let q = question {
                            Text(q.question)
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 16)
                        }
                    }
                    .padding(.vertical, 24)
                }
                .frame(height: 110)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                
                if let q = question {
                    let choices = buildChoices(q)
                    
                    HStack(spacing: 12) {
                        ForEach(choiceOrder, id: \.self) { index in
                            let choice = choices[index]
                            let isSelected = selectedEmoji == choice.emoji
                            let isThisCorrect = choice.emoji == q.correct.emoji
                            
                            ChoiceButton(
                                item: choice,
                                state: buttonState(
                                    isSelected: isSelected,
                                    isThisCorrect: isThisCorrect,
                                    hasAnswered: selectedEmoji != nil
                                )
                            ) {
                                guard selectedEmoji == nil else { return }
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                    selectedEmoji = choice.emoji
                                    isCorrect = isThisCorrect
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                    dismissCard()
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }

                if let correct = isCorrect {
                    HStack(spacing: 8) {
                        Text(correct ? "✅" : "❌")
                            .font(.system(size: 22))
                        Text(correct ? "Amazing! You got it! 🎉" : "Oops! Try again next time!")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(correct ? Color(red: 0.1, green: 0.6, blue: 0.3) : Color(red: 0.8, green: 0.2, blue: 0.2))
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 20)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(correct ? Color.green.opacity(0.12) : Color.red.opacity(0.12))
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .transition(.scale.combined(with: .opacity))
                }
                
                Button(action: dismissCard) {
                    Text("Close")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.vertical, 12)
                }
                .padding(.top, 8)
                .padding(.bottom, 4)
            }
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .shadow(color: .black.opacity(0.25), radius: 30, x: 0, y: 10)
            )
            .padding(.horizontal, 24)
            .offset(y: cardOffset)
            .onAppear {
                question = QuizData.question(for: data.colorName)
                choiceOrder = [0, 1, 2].shuffled()
                withAnimation(.spring(response: 0.55, dampingFraction: 0.75)) {
                    cardOffset = 0
                }
            }
        }
    }
    
    
    func buildChoices(_ q: QuizQuestion) -> [QuizItem] {
        return [q.correct, q.wrongA, q.wrongB]
    }
    
    func buttonState(isSelected: Bool, isThisCorrect: Bool, hasAnswered: Bool) -> ChoiceState {
        guard hasAnswered else { return .idle }
        if isSelected && isThisCorrect { return .correct }
        if isSelected && !isThisCorrect { return .wrong }
        if !isSelected && isThisCorrect { return .revealCorrect }
        return .dimmed
    }
    
    var headerGradient: [Color] {
        let ui = data.uiColor
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        let base = Color(red: Double(r), green: Double(g), blue: Double(b))
        return [base.opacity(0.85), base]
    }
    
    func dismissCard() {
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            cardOffset = 500
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            onDismiss()
        }
    }
}

enum ChoiceState {
    case idle
    case correct
    case wrong
    case revealCorrect
    case dimmed
}

struct ChoiceButton: View {
    let item: QuizItem
    let state: ChoiceState
    let action: () -> Void
    
    @State private var isPressed = false
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(item.emoji)
                    .font(.system(size: 42))
                    .scaleEffect(state == .correct ? 1.2 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.5), value: state)
                
                Text(item.name)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(borderColor, lineWidth: borderWidth)
                    )
                    .shadow(
                        color: shadowColor,
                        radius: state == .correct ? 12 : 4,
                        x: 0, y: 3
                    )
            )
        }
        .buttonStyle(BounceButtonStyle())
        .disabled(state != .idle)
        .scaleEffect(state == .correct ? 1.05 : (state == .dimmed ? 0.95 : 1.0))
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: state)
    }
    
    var backgroundColor: Color {
        switch state {
        case .idle: return Color.white.opacity(0.9)
        case .correct: return Color(red: 0.85, green: 1.0, blue: 0.88)
        case .wrong: return Color(red: 1.0, green: 0.85, blue: 0.85)
        case .revealCorrect: return Color(red: 0.85, green: 1.0, blue: 0.88).opacity(0.6)
        case .dimmed: return Color.white.opacity(0.4)
        }
    }
    
    var borderColor: Color {
        switch state {
        case .idle: return Color.gray.opacity(0.15)
        case .correct: return Color.green
        case .wrong: return Color.red
        case .revealCorrect: return Color.green.opacity(0.5)
        case .dimmed: return Color.clear
        }
    }
    
    var borderWidth: CGFloat {
        switch state {
        case .idle, .dimmed: return 1
        default: return 2.5
        }
    }
    
    var labelColor: Color {
        switch state {
        case .idle, .revealCorrect: return .primary
        case .correct: return Color(red: 0.1, green: 0.5, blue: 0.2)
        case .wrong: return Color(red: 0.7, green: 0.1, blue: 0.1)
        case .dimmed: return .secondary
        }
    }
    
    var shadowColor: Color {
        switch state {
        case .correct: return Color.green.opacity(0.35)
        case .wrong: return Color.red.opacity(0.2)
        default: return Color.black.opacity(0.08)
        }
    }
}
