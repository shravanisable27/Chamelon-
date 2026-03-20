//
//  StoryColorGameView.swift
//  Chameleon
//

import SwiftUI

// MARK: - Models

struct SceneObject: Identifiable {
    let id: String
    let label: String
    let emoji: String
    let correctColor: Color
    let correctColorName: String
    /// Normalized position (0–1) in the scene canvas. x=0 left, y=0 top.
    let canvasPosition: CGPoint
    /// Font size of the emoji in the scene canvas.
    let canvasSize: CGFloat
    /// Z-layer so foreground objects draw on top.
    let zIndex: Double
}

struct StorySceneDef: Identifiable {
    let id = UUID()
    let title: String
    let narrative: String
    let sceneEmoji: String
    let skyColor: Color
    let groundColor: Color
    /// Fraction of canvas height taken up by sky (rest is ground).
    let horizonFraction: CGFloat
    let objects: [SceneObject]
    /// Mood message shown after the scene is completed.
    let moodEmoji: String
    let moodTitle: String
    let moodMessage: String
    enum SceneKind { case garden, farm, ocean, space, jungle }
    let kind: SceneKind
}

struct ColorOption: Identifiable {
    let id = UUID()
    let name: String
    let hex: String
    let pattern: String
}

// MARK: - Main Game View

struct StoryColorGameView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isPad: Bool { sizeClass == .regular }

    @State private var currentObjectIndex = 0
    @State private var coloredObjects: [String: Color] = [:]
    @State private var selectedOption: String? = nil
    @State private var isCorrect: Bool? = nil
    @State private var score: Int = 0
    @State private var wrongShake: String? = nil
    @State private var showMood = false      // mood reveal after scene done
    @State private var showReveal = false    // final reveal / next button
    @State private var wrongCount: Int = 0  // wrong answers for THIS object attempt
    @State private var completedSceneCount: Int = 0
    /// Reshuffled queue of scene indices — refills automatically when exhausted
    @State private var sceneQueue: [Int] = []

    let scenes: [StorySceneDef] = StorySceneDef.allScenes

    // Always pull the current scene from the front of the queue
    var currentSceneIndex: Int { sceneQueue.first ?? 0 }
    var currentScene: StorySceneDef { scenes[currentSceneIndex] }
    var currentObject: SceneObject { currentScene.objects[currentObjectIndex] }
    var currentOptions: [ColorOption] { StorySceneDef.options(for: currentObject.id, sceneKind: currentScene.kind) }

    var body: some View {
        ZStack {
            // Parchment background
            LinearGradient(
                colors: [Color(red: 1.0, green: 0.97, blue: 0.88), Color(red: 0.97, green: 0.90, blue: 0.74)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            RoundedRectangle(cornerRadius: 0)
                .stroke(Color(red: 0.78, green: 0.6, blue: 0.3).opacity(0.25), lineWidth: 5)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                storyHeader

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {

                        // ── TITLE + NARRATIVE ──
                        VStack(spacing: 4) {
                            Text(currentScene.title)
                                .font(.system(size: isPad ? 28 : 21, weight: .black, design: .rounded))
                                .foregroundStyle(LinearGradient(
                                    colors: [Color(red: 0.6, green: 0.3, blue: 0.0), Color(red: 0.85, green: 0.45, blue: 0.0)],
                                    startPoint: .leading, endPoint: .trailing
                                ))
                            Text(currentScene.narrative)
                                .font(.system(size: isPad ? 16 : 13, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(red: 0.45, green: 0.3, blue: 0.1))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, isPad ? 60 : 30)
                        }
                        .padding(.top, 4)

                        // ── SCENE PICTURE (like the reference image) ──
                        ScenePictureView(
                            scene: currentScene,
                            coloredObjects: coloredObjects,
                            currentID: currentObject.id
                        )
                        .padding(.horizontal, isPad ? 28 : 16)

                        // Progress dots
                        HStack(spacing: 8) {
                            ForEach(Array(currentScene.objects.enumerated()), id: \.offset) { i, obj in
                                let done = coloredObjects[obj.id] != nil
                                let active = i == currentObjectIndex
                                Circle()
                                    .fill(done
                                          ? Color(red: 0.18, green: 0.68, blue: 0.35)
                                          : (active ? Color(red: 0.85, green: 0.45, blue: 0.0) : Color.black.opacity(0.12)))
                                    .frame(width: active ? 13 : 9, height: active ? 13 : 9)
                                    .animation(.spring(response: 0.3), value: active)
                            }
                        }

                        // ── QUESTION ──
                        VStack(spacing: 4) {
                            HStack(spacing: 10) {
                                Text(currentObject.emoji)
                                    .font(.system(size: isPad ? 54 : 40))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("What color is the")
                                        .font(.system(size: isPad ? 16 : 13, weight: .semibold, design: .rounded))
                                        .foregroundColor(Color(red: 0.45, green: 0.3, blue: 0.1))
                                    Text(currentObject.label + "?")
                                        .font(.system(size: isPad ? 28 : 21, weight: .black, design: .rounded))
                                        .foregroundColor(Color(red: 0.2, green: 0.12, blue: 0.0))
                                }
                            }
                            .padding(.horizontal, isPad ? 28 : 20)
                            .padding(.vertical, isPad ? 16 : 12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color.white.opacity(0.7))
                                    .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
                            )
                            .padding(.horizontal, isPad ? 28 : 16)

                            Text("Question \(currentObjectIndex + 1) of \(currentScene.objects.count)")
                                .font(.system(size: isPad ? 13 : 11, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(red: 0.55, green: 0.4, blue: 0.2))
                        }
                        .id(currentObjectIndex)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))

                        // ── ANSWER OPTIONS ──
                        let optionColumns = (sizeClass == .regular)
                            ? [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]
                            : [GridItem(.flexible()), GridItem(.flexible())]
                        LazyVGrid(columns: optionColumns, spacing: 12) {
                            ForEach(currentOptions) { option in
                                StoryOptionButton(
                                    option: option,
                                    isSelected: selectedOption == option.name,
                                    isCorrect: option.name == currentObject.correctColorName,
                                    hasAnswered: selectedOption != nil,
                                    isShaking: wrongShake == option.name
                                ) {
                                    guard selectedOption == nil else { return }
                                    let correct = option.name == currentObject.correctColorName
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                        selectedOption = option.name
                                        isCorrect = correct
                                        if correct {
                                            // Deduct 5 pts per wrong attempt already made
                                            let earned = max(0, 15 - wrongCount * 5)
                                            score += earned
                                            coloredObjects[currentObject.id] = currentObject.correctColor
                                        } else {
                                            wrongCount += 1
                                            wrongShake = option.name
                                            // Deduct 3 pts for each wrong tap (min score never below 0)
                                            score = max(0, score - 3)
                                        }
                                    }
                                    if !correct {
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                                            withAnimation { wrongShake = nil }
                                        }
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
                                            withAnimation { selectedOption = nil; isCorrect = nil }
                                        }
                                    } else {
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                                            advanceObject()
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, isPad ? 28 : 16)

                        // Feedback banner
                        if let correct = isCorrect {
                            HStack(spacing: 8) {
                                Text(correct ? "✅" : "❌").font(.system(size: 20))
                                Text(correct
                                     ? "Yes! The \(currentObject.label) is \(currentObject.correctColorName)! 🎉"
                                     : "Not quite! Try again 👀")
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(correct
                                                     ? Color(red: 0.08, green: 0.5, blue: 0.22)
                                                     : Color(red: 0.7, green: 0.12, blue: 0.1))
                                    .multilineTextAlignment(.center)
                                if !correct && wrongCount > 0 {
                                    Text("-3 pts")
                                        .font(.system(size: 12, weight: .black, design: .rounded))
                                        .foregroundColor(.red)
                                }
                            }
                            .padding(.horizontal, 18).padding(.vertical, 12)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(correct ? Color.green.opacity(0.1) : Color.red.opacity(0.1))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(correct ? Color.green.opacity(0.3) : Color.red.opacity(0.3), lineWidth: 1.5)
                                    )
                            )
                            .padding(.horizontal, 16)
                            .transition(.scale.combined(with: .opacity))
                        }

                        Spacer(minLength: 30)
                    }
                    .padding(.top, 6)
                    .frame(maxWidth: isPad ? 720 : .infinity)
                    .frame(maxWidth: .infinity)
                }
            }

            // ── MOOD REVEAL OVERLAY ──
            if showMood {
                SceneMoodView(
                    scene: currentScene,
                    coloredObjects: coloredObjects,
                    onContinue: {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                            showMood = false
                            showReveal = true
                        }
                    }
                )
            }

            // ── FINAL REVEAL OVERLAY ──
            if showReveal {
                SceneRevealView(
                    scene: currentScene,
                    coloredObjects: coloredObjects,
                    score: score,
                    isAllDone: false,
                    onNext: { nextScene() },
                    onExit: { saveScore(); dismiss() }
                )
            }
        }
        .navigationBarHidden(true)
        .onAppear { initQueue() }
    }

    /// Builds a freshly shuffled queue of all scene indices.
    /// When the queue runs out, a new shuffle is generated so play is infinite.
    func initQueue() {
        sceneQueue = Array(0..<scenes.count).shuffled()
    }

    func advanceObject() {
        withAnimation(.easeInOut(duration: 0.22)) {
            isCorrect = nil
            selectedOption = nil
            wrongCount = 0
        }
        let next = currentObjectIndex + 1
        if next < currentScene.objects.count {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                currentObjectIndex = next
            }
        } else {
            // Show mood first, then final reveal
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
                showMood = true
            }
        }
    }

    func nextScene() {
        // Pop the scene we just finished
        if !sceneQueue.isEmpty { sceneQueue.removeFirst() }
        // Refill with a fresh shuffle if exhausted (but avoid repeating the scene we just played)
        if sceneQueue.isEmpty {
            let lastPlayed = currentSceneIndex
            sceneQueue = Array(0..<scenes.count).shuffled()
            // Move the last-played scene to the back so it doesn't repeat immediately
            if let idx = sceneQueue.firstIndex(of: lastPlayed), sceneQueue.count > 1 {
                sceneQueue.remove(at: idx)
                sceneQueue.append(lastPlayed)
            }
        }
        completedSceneCount += 1
        currentObjectIndex = 0
        coloredObjects = [:]
        selectedOption = nil
        isCorrect = nil
        wrongCount = 0
        withAnimation { showReveal = false; showMood = false }
    }

    func saveScore() {
        let existing = UserDefaults.standard.integer(forKey: "huezoo_total_score")
        UserDefaults.standard.set(existing + score, forKey: "huezoo_total_score")
    }

    var storyHeader: some View {
        HStack {
            Button(action: { saveScore(); dismiss() }) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.85, green: 0.65, blue: 0.3).opacity(0.22))
                        .frame(width: isPad ? 48 : 40, height: isPad ? 48 : 40)
                    Image(systemName: "xmark")
                        .font(.system(size: isPad ? 17 : 14, weight: .bold))
                        .foregroundColor(Color(red: 0.5, green: 0.3, blue: 0.1))
                }
            }
            Spacer()
            HStack(spacing: 4) {
                Text("⭐️").font(.system(size: isPad ? 17 : 13))
                Text("\(score)")
                    .font(.system(size: isPad ? 18 : 14, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 0.45, green: 0.28, blue: 0.0))
            }
            .padding(.horizontal, isPad ? 18 : 12).padding(.vertical, isPad ? 8 : 6)
            .background(Capsule().fill(Color(red: 0.85, green: 0.65, blue: 0.3).opacity(0.18)))
        }
        .padding(.horizontal, isPad ? 28 : 20)
        .padding(.top, UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first?.safeAreaInsets.top ?? 44)
        .padding(.bottom, 8)
    }
}

private extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}

// MARK: - Scene Picture View

struct ScenePictureView: View {
    let scene: StorySceneDef
    let coloredObjects: [String: Color]
    let currentID: String
    @State private var pulse = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    private var isPad: Bool { sizeClass == .regular }

    var body: some View {
        let sceneHeight: CGFloat = isPad ? 320 : 200
        Color.clear
            .frame(maxWidth: .infinity, minHeight: sceneHeight, maxHeight: sceneHeight)
            .overlay(
                GeometryReader { geo in
                    sceneContent(size: geo.size)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color(red: 0.78, green: 0.6, blue: 0.3).opacity(0.28), lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 4)
            .onAppear { pulse = true }
            .onChange(of: currentID) { _ in
                pulse = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { pulse = true }
            }
    }

    @ViewBuilder
    private func sceneContent(size: CGSize) -> some View {
        let W = size.width
        let H = size.height
        let groundH = H * (1.0 - scene.horizonFraction)

        ZStack {
            // Sky — fill entire canvas
            scene.skyColor
                .frame(width: W, height: H)

            // Elliptical hill ground
            Ellipse()
                .fill(scene.groundColor)
                .frame(width: W * 1.5, height: groundH * 2.5)
                .position(x: W * 0.5, y: H * scene.horizonFraction + groundH * 0.35)

            // Emoji objects, sorted back-to-front
            ForEach(scene.objects.sorted(by: { $0.zIndex < $1.zIndex })) { obj in
                let isColored = coloredObjects[obj.id] != nil
                let isCurrent = obj.id == currentID
                let pad: CGFloat = obj.canvasSize * 0.6 + 12
                let cx = min(max(obj.canvasPosition.x * W, pad), W - pad)
                let cy = min(max(obj.canvasPosition.y * H, pad), H - pad)

                emojiNode(obj: obj, isColored: isColored, isCurrent: isCurrent)
                    .position(x: cx, y: cy)
                    .zIndex(obj.zIndex)
            }
        }
        .frame(width: W, height: H)
    }

    @ViewBuilder
    private func emojiNode(obj: SceneObject, isColored: Bool, isCurrent: Bool) -> some View {
        let s = obj.canvasSize
        VStack(spacing: 2) {
            ZStack {
                if isCurrent {
                    Circle()
                        .fill(Color.orange.opacity(0.22))
                        .frame(width: s + 20, height: s + 20)
                        .scaleEffect(pulse ? 1.22 : 0.88)
                        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
                }
                if isColored, let c = coloredObjects[obj.id] {
                    Circle()
                        .fill(c.opacity(0.30))
                        .frame(width: s + 10, height: s + 10)
                }
                Text(obj.emoji)
                    .font(.system(size: s))
                    .grayscale(isColored ? 0 : (isCurrent ? 0 : 0.9))
                    .scaleEffect(isCurrent && pulse ? 1.08 : 1.0)
                    .animation(
                        isCurrent ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : .default,
                        value: pulse
                    )
                if isCurrent {
                    Circle()
                        .stroke(Color.orange, style: StrokeStyle(lineWidth: 2.5, dash: [5, 3]))
                        .frame(width: s + 8, height: s + 8)
                }
            }
            if isCurrent || isColored {
                Text(obj.label)
                    .font(.system(size: isPad ? 10 : 8, weight: .black, design: .rounded))
                    .foregroundColor(isCurrent ? .orange : Color(red: 0.15, green: 0.1, blue: 0.0))
                    .padding(.horizontal, 5).padding(.vertical, 2)
                    .background(Capsule().fill(isCurrent ? Color.orange.opacity(0.15) : Color.white.opacity(0.88)))
            }
        }
    }
}

// MARK: - Scene Mood View
// Shown after all objects in a scene are answered, before the final score card.

struct SceneMoodView: View {
    let scene: StorySceneDef
    let coloredObjects: [String: Color]
    let onContinue: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            // Blurred scene colours as background wash
            LinearGradient(colors: [scene.skyColor.opacity(0.85), scene.groundColor.opacity(0.85)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            Color.black.opacity(0.35).ignoresSafeArea()

            VStack(spacing: 22) {

                // Big mood emoji
                Text(scene.moodEmoji)
                    .font(.system(size: 80))
                    .scaleEffect(appeared ? 1.0 : 0.3)
                    .animation(.spring(response: 0.55, dampingFraction: 0.6).delay(0.1), value: appeared)

                // Mood title
                Text(scene.moodTitle)
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.25), radius: 4, x: 0, y: 2)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.25), value: appeared)

                // Mood message
                Text(scene.moodMessage)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .opacity(appeared ? 1 : 0)
                    .animation(.easeOut(duration: 0.5).delay(0.35), value: appeared)

                // Mini colored scene recap
                HStack(spacing: 10) {
                    ForEach(scene.objects) { obj in
                        let color = coloredObjects[obj.id] ?? obj.correctColor
                        VStack(spacing: 3) {
                            ZStack {
                                Circle()
                                    .fill(color.opacity(0.9))
                                    .frame(width: 44, height: 44)
                                    .shadow(color: color.opacity(0.5), radius: 6, x: 0, y: 3)
                                Text(obj.emoji)
                                    .font(.system(size: 22))
                            }
                            Text(obj.correctColorName)
                                .font(.system(size: 8, weight: .black, design: .rounded))
                                .foregroundColor(.white.opacity(0.9))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.45), value: appeared)

                // Continue button
                Button(action: onContinue) {
                    HStack(spacing: 8) {
                        Text("See Your Score!")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                        Image(systemName: "star.fill")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 30).padding(.vertical, 15)
                    .background(
                        Capsule()
                            .fill(LinearGradient(
                                colors: [Color(red: 0.85, green: 0.5, blue: 0.0), Color(red: 0.95, green: 0.3, blue: 0.1)],
                                startPoint: .leading, endPoint: .trailing
                            ))
                    )
                    .shadow(color: Color.orange.opacity(0.5), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(BounceButtonStyle())
                .opacity(appeared ? 1 : 0)
                .animation(.easeOut(duration: 0.5).delay(0.6), value: appeared)
            }
            .padding(30)
        }
        .onAppear { withAnimation { appeared = true } }
    }
}

// MARK: - Scene Reveal View (score card)

struct SceneRevealView: View {
    let scene: StorySceneDef
    let coloredObjects: [String: Color]
    let score: Int
    let isAllDone: Bool
    let onNext: () -> Void
    let onExit: () -> Void

    @State private var cardScale: CGFloat = 0.82
    @State private var cardOpacity: Double = 0
    @State private var emojiPop = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.48).ignoresSafeArea()

            VStack(spacing: 16) {
                Text("🎨")
                    .font(.system(size: 64))
                    .scaleEffect(emojiPop ? 1.0 : 0.4)

                Text("Scene complete!")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.0))
                    .multilineTextAlignment(.center)

                // Fully-colored mini scene
                ZStack {
                    LinearGradient(colors: [scene.skyColor, scene.groundColor], startPoint: .top, endPoint: .bottom)
                    HStack(spacing: 10) {
                        ForEach(scene.objects) { obj in
                            let color = coloredObjects[obj.id] ?? obj.correctColor
                            VStack(spacing: 4) {
                                Text(obj.emoji)
                                    .font(.system(size: 30))
                                Text(obj.label)
                                    .font(.system(size: 9, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(color)
                                    .shadow(color: color.opacity(0.5), radius: 6, x: 0, y: 3)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(.white.opacity(0.3), lineWidth: 1.5)
                            )
                        }
                    }
                    .padding(14)
                }
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.white.opacity(0.25), lineWidth: 2)
                )
                .shadow(color: .black.opacity(0.15), radius: 10, x: 0, y: 5)

                HStack(spacing: 12) {
                    ForEach(scene.objects) { obj in
                        let color = coloredObjects[obj.id] ?? obj.correctColor
                        VStack(spacing: 3) {
                            Circle()
                                .fill(color)
                                .frame(width: 20, height: 20)
                                .overlay(Circle().stroke(.white.opacity(0.4), lineWidth: 1.5))
                                .shadow(color: color.opacity(0.4), radius: 4, x: 0, y: 2)
                            Text(obj.correctColorName)
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundColor(Color(red: 0.4, green: 0.28, blue: 0.08))
                        }
                    }
                }

                Text("⭐️ \(score) points!")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .foregroundColor(Color(red: 0.65, green: 0.38, blue: 0.0))

                HStack(spacing: 12) {
                    Button(action: onExit) {
                        Text("Exit")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 0.5, green: 0.35, blue: 0.1))
                            .padding(.horizontal, 22).padding(.vertical, 12)
                            .background(Capsule().stroke(Color(red: 0.75, green: 0.55, blue: 0.25), lineWidth: 2))
                    }
                    Button(action: onNext) {
                        HStack(spacing: 5) {
                            Text("Next Story!")
                            Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold))
                        }
                        .font(.system(size: 15, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24).padding(.vertical, 13)
                        .background(Capsule().fill(LinearGradient(
                            colors: [Color(red: 0.85, green: 0.5, blue: 0.0), Color(red: 0.95, green: 0.3, blue: 0.1)],
                            startPoint: .leading, endPoint: .trailing
                        )))
                        .shadow(color: Color.orange.opacity(0.35), radius: 8, x: 0, y: 4)
                    }
                    .buttonStyle(BounceButtonStyle())
                }
            }
            .padding(24)
            .background(
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Color(red: 1.0, green: 0.98, blue: 0.92), Color(red: 1.0, green: 0.93, blue: 0.80)],
                        startPoint: .top, endPoint: .bottom
                    ))
                    .shadow(color: .black.opacity(0.22), radius: 28, x: 0, y: 10)
            )
            .padding(.horizontal, 18)
            .scaleEffect(cardScale).opacity(cardOpacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.52, dampingFraction: 0.68)) {
                cardScale = 1.0; cardOpacity = 1.0
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55).delay(0.2)) {
                emojiPop = true
            }
        }
    }
}

// MARK: - Option Button

struct StoryOptionButton: View {
    let option: ColorOption
    let isSelected: Bool
    let isCorrect: Bool
    let hasAnswered: Bool
    let isShaking: Bool
    let action: () -> Void

    @State private var shakeOffset: CGFloat = 0

    var body: some View {
        if #available(iOS 17.0, *) {
            Button(action: action) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(swatchColor)
                            .frame(width: 52, height: 52)
                        Text(option.pattern)
                            .font(.system(size: 20))
                            .opacity(0.55)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(borderColor, lineWidth: borderWidth)
                            .frame(width: 52, height: 52)
                    )

                    Text(option.name)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(labelColor)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)

                    Spacer()

                    if hasAnswered {
                        if isSelected {
                            Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(isCorrect ? .green : .red)
                        } else if isCorrect {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundColor(.green.opacity(0.7))
                        }
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(bgColor)
                        .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(borderColor, lineWidth: borderWidth)
                )
            }
            .buttonStyle(BounceButtonStyle())
            .disabled(hasAnswered && isCorrect)
            .offset(x: shakeOffset)
            .onChange(of: isShaking) { _, shaking in
                guard shaking else { return }
                withAnimation(.easeInOut(duration: 0.07).repeatCount(5, autoreverses: true)) { shakeOffset = 8 }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { withAnimation { shakeOffset = 0 } }
            }
        } else {
            EmptyView()
        }
    }

    var swatchColor: Color { Color(hex: option.hex) ?? Color(white: 0.8) }
    var bgColor: Color {
        guard hasAnswered else { return .white }
        if isSelected && isCorrect  { return Color(red: 0.88, green: 1.0,  blue: 0.9) }
        if isSelected && !isCorrect { return Color(red: 1.0,  green: 0.88, blue: 0.88) }
        if !isSelected && isCorrect { return Color(red: 0.88, green: 1.0,  blue: 0.9).opacity(0.6) }
        return Color.white.opacity(0.5)
    }
    var borderColor: Color {
        guard hasAnswered else { return Color.gray.opacity(0.14) }
        if isSelected && isCorrect  { return .green }
        if isSelected && !isCorrect { return .red }
        if !isSelected && isCorrect { return Color.green.opacity(0.55) }
        return Color.clear
    }
    var borderWidth: CGFloat { hasAnswered && (isSelected || (!isSelected && isCorrect)) ? 2.5 : 1 }
    var labelColor: Color {
        guard hasAnswered else { return Color(red: 0.18, green: 0.12, blue: 0.0) }
        if isSelected && isCorrect  { return Color(red: 0.08, green: 0.48, blue: 0.18) }
        if isSelected && !isCorrect { return Color(red: 0.68, green: 0.08, blue: 0.08) }
        if !isSelected && isCorrect { return Color(red: 0.08, green: 0.48, blue: 0.18) }
        return .secondary
    }
}

// MARK: - Scene & Option Data

extension StorySceneDef {
    static var allScenes: [StorySceneDef] { [gardenScene, farmScene, oceanScene, spaceScene, jungleScene] }

    // ── GARDEN SCENE ──
    // Layout mirrors reference image: sun top-left, clouds top-center/right,
    // tree center, bee mid-left, cow bottom-right.
    static var gardenScene: StorySceneDef {
        StorySceneDef(
            title: "🌻 The Sunny Garden",
            narrative: "Help color this beautiful garden! Tap each glowing object.",
            sceneEmoji: "🌳",
            skyColor: Color(red: 0.40, green: 0.76, blue: 0.96),
            groundColor: Color(red: 0.30, green: 0.72, blue: 0.30),
            horizonFraction: 0.62,
            objects: [
                SceneObject(id: "sun",    label: "Sun",    emoji: "☀️",
                            correctColor: Color(red: 1.0, green: 0.85, blue: 0.0),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.20, y: 0.22),
                            canvasSize: 48, zIndex: 1),
                SceneObject(id: "cloud1", label: "Cloud",  emoji: "☁️",
                            correctColor: Color(red: 0.97, green: 0.97, blue: 0.97),
                            correctColorName: "White",
                            canvasPosition: CGPoint(x: 0.52, y: 0.18),
                            canvasSize: 40, zIndex: 1),
                SceneObject(id: "cloud2", label: "Cloud 2",emoji: "☁️",
                            correctColor: Color(red: 0.97, green: 0.97, blue: 0.97),
                            correctColorName: "White",
                            canvasPosition: CGPoint(x: 0.78, y: 0.22),
                            canvasSize: 34, zIndex: 1),
                SceneObject(id: "tree",   label: "Tree",   emoji: "🌳",
                            correctColor: Color(red: 0.22, green: 0.62, blue: 0.22),
                            correctColorName: "Green",
                            canvasPosition: CGPoint(x: 0.42, y: 0.62),
                            canvasSize: 64, zIndex: 2),
                SceneObject(id: "bee",    label: "Bee",    emoji: "🐝",
                            correctColor: Color(red: 0.98, green: 0.82, blue: 0.1),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.24, y: 0.60),
                            canvasSize: 26, zIndex: 3),
                SceneObject(id: "cow",    label: "Cow",    emoji: "🐄",
                            correctColor: Color(red: 0.94, green: 0.93, blue: 0.90),
                            correctColorName: "White",
                            canvasPosition: CGPoint(x: 0.73, y: 0.80),
                            canvasSize: 38, zIndex: 3),
            ],
            moodEmoji: "😊",
            moodTitle: "Bright & Cheerful!",
            moodMessage: "All those warm yellows and greens make this garden feel alive and happy. Great coloring!",
            kind: .garden
        )
    }

    // ── FARM SCENE ──
    static var farmScene: StorySceneDef {
        StorySceneDef(
            title: "🐄 Down on the Farm",
            narrative: "The farm needs your colors! Tap the glowing things.",
            sceneEmoji: "🏡",
            skyColor: Color(red: 0.62, green: 0.84, blue: 0.98),
            groundColor: Color(red: 0.46, green: 0.72, blue: 0.28),
            horizonFraction: 0.55,
            objects: [
                SceneObject(id: "barn",    label: "Barn",    emoji: "🏚️",
                            correctColor: Color(red: 0.82, green: 0.14, blue: 0.14),
                            correctColorName: "Brown",
                            canvasPosition: CGPoint(x: 0.24, y: 0.52),
                            canvasSize: 56, zIndex: 2),
                SceneObject(id: "hay",     label: "Hay",     emoji: "🌾",
                            correctColor: Color(red: 0.9, green: 0.74, blue: 0.22),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.54, y: 0.74),
                            canvasSize: 34, zIndex: 2),
                SceneObject(id: "tractor", label: "Tractor", emoji: "🚜",
                            correctColor: Color(red: 0.12, green: 0.55, blue: 0.12),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.76, y: 0.62),
                            canvasSize: 46, zIndex: 3),
                SceneObject(id: "carrot",  label: "Carrot",  emoji: "🥕",
                            correctColor: Color(red: 1.0, green: 0.5, blue: 0.1),
                            correctColorName: "Orange",
                            canvasPosition: CGPoint(x: 0.40, y: 0.82),
                            canvasSize: 28, zIndex: 3),
                SceneObject(id: "sky_farm",label: "Sky",     emoji: "🌤️",
                            correctColor: Color(red: 0.62, green: 0.84, blue: 0.98),
                            correctColorName: "Blue",
                            canvasPosition: CGPoint(x: 0.74, y: 0.22),
                            canvasSize: 34, zIndex: 1),
            ],
            moodEmoji: "🌾",
            moodTitle: "Warm & Busy!",
            moodMessage: "Reds, greens, and oranges make the farm feel full of life and harvest goodness!",
            kind: .farm
        )
    }

    // ── OCEAN SCENE ──
    static var oceanScene: StorySceneDef {
        StorySceneDef(
            title: "🐠 Under the Sea",
            narrative: "Dive in and bring the ocean to life with color!",
            sceneEmoji: "🌊",
            skyColor: Color(red: 0.08, green: 0.35, blue: 0.78),
            groundColor: Color(red: 0.04, green: 0.20, blue: 0.50),
            horizonFraction: 0.30,
            objects: [
                SceneObject(id: "wave",     label: "Waves",    emoji: "🌊",
                            correctColor: Color(red: 0.08, green: 0.38, blue: 0.82),
                            correctColorName: "Blue",
                            canvasPosition: CGPoint(x: 0.50, y: 0.22),
                            canvasSize: 40, zIndex: 1),
                SceneObject(id: "crab",     label: "Crab",     emoji: "🦀",
                            correctColor: Color(red: 0.98, green: 0.25, blue: 0.18),
                            correctColorName: "Red",
                            canvasPosition: CGPoint(x: 0.22, y: 0.80),
                            canvasSize: 34, zIndex: 3),
                SceneObject(id: "seaweed",  label: "Seaweed",  emoji: "🌿",
                            correctColor: Color(red: 0.14, green: 0.56, blue: 0.2),
                            correctColorName: "Green",
                            canvasPosition: CGPoint(x: 0.72, y: 0.76),
                            canvasSize: 30, zIndex: 2),
                SceneObject(id: "dolphin",  label: "Dolphin",  emoji: "🐬",
                            correctColor: Color(red: 0.42, green: 0.60, blue: 0.78),
                            correctColorName: "Blue",
                            canvasPosition: CGPoint(x: 0.58, y: 0.50),
                            canvasSize: 44, zIndex: 3),
                SceneObject(id: "coral",    label: "Coral",    emoji: "🪸",
                            correctColor: Color(red: 0.96, green: 0.35, blue: 0.35),
                            correctColorName: "Pink",
                            canvasPosition: CGPoint(x: 0.38, y: 0.84),
                            canvasSize: 30, zIndex: 2),
            ],
            moodEmoji: "🌊",
            moodTitle: "Cool & Calm!",
            moodMessage: "Blues, greens, and pinks give the ocean a peaceful, magical feeling. Wonderful!",
            kind: .ocean
        )
    }

    // ── SPACE SCENE ──
    static var spaceScene: StorySceneDef {
        StorySceneDef(
            title: "🚀 Blast Off to Space!",
            narrative: "Paint the cosmos! What color are things in space?",
            sceneEmoji: "🌌",
            skyColor: Color(red: 0.04, green: 0.04, blue: 0.18),
            groundColor: Color(red: 0.08, green: 0.05, blue: 0.28),
            horizonFraction: 0.85,
            objects: [
                SceneObject(id: "moon",    label: "Moon",     emoji: "🌕",
                            correctColor: Color(red: 0.95, green: 0.90, blue: 0.65),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.76, y: 0.22),
                            canvasSize: 46, zIndex: 1),
                SceneObject(id: "rocket",  label: "Rocket",   emoji: "🚀",
                            correctColor: Color(red: 0.85, green: 0.85, blue: 0.90),
                            correctColorName: "Grey",
                            canvasPosition: CGPoint(x: 0.24, y: 0.50),
                            canvasSize: 50, zIndex: 2),
                SceneObject(id: "planet",  label: "Planet",   emoji: "",
                            correctColor: Color(red: 0.88, green: 0.65, blue: 0.35),
                            correctColorName: "Orange",
                            canvasPosition: CGPoint(x: 0.60, y: 0.52),
                            canvasSize: 46, zIndex: 2),
                SceneObject(id: "star",    label: "Star",     emoji: "⭐️",
                            correctColor: Color(red: 1.0, green: 0.92, blue: 0.30),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.40, y: 0.24),
                            canvasSize: 28, zIndex: 1),
                SceneObject(id: "comet",   label: "Comet",    emoji: "☄️",
                            correctColor: Color(red: 0.98, green: 0.55, blue: 0.15),
                            correctColorName: "Orange",
                            canvasPosition: CGPoint(x: 0.70, y: 0.74),
                            canvasSize: 30, zIndex: 2),
            ],
            moodEmoji: "🌌",
            moodTitle: "Mysterious & Magical!",
            moodMessage: "Deep dark blues with bright yellows and oranges make space feel full of wonder and adventure!",
            kind: .space
        )
    }

    // ── JUNGLE SCENE ──
    static var jungleScene: StorySceneDef {
        StorySceneDef(
            title: "🦜 Deep in the Jungle!",
            narrative: "Color the wild jungle! Find each glowing creature.",
            sceneEmoji: "🌴",
            skyColor: Color(red: 0.20, green: 0.58, blue: 0.22),
            groundColor: Color(red: 0.10, green: 0.34, blue: 0.12),
            horizonFraction: 0.50,
            objects: [
                SceneObject(id: "parrot",  label: "Parrot",   emoji: "🦜",
                            correctColor: Color(red: 0.22, green: 0.72, blue: 0.28),
                            correctColorName: "Green",
                            canvasPosition: CGPoint(x: 0.74, y: 0.30),
                            canvasSize: 40, zIndex: 2),
                SceneObject(id: "tiger",   label: "Tiger",    emoji: "🐯",
                            correctColor: Color(red: 0.98, green: 0.58, blue: 0.12),
                            correctColorName: "Orange",
                            canvasPosition: CGPoint(x: 0.32, y: 0.72),
                            canvasSize: 46, zIndex: 3),
                SceneObject(id: "flower_j",label: "Flower",   emoji: "🌺",
                            correctColor: Color(red: 0.96, green: 0.20, blue: 0.42),
                            correctColorName: "Pink",
                            canvasPosition: CGPoint(x: 0.64, y: 0.78),
                            canvasSize: 28, zIndex: 2),
                SceneObject(id: "frog_j",  label: "Frog",     emoji: "🐸",
                            correctColor: Color(red: 0.22, green: 0.82, blue: 0.22),
                            correctColorName: "Green",
                            canvasPosition: CGPoint(x: 0.20, y: 0.56),
                            canvasSize: 30, zIndex: 2),
                SceneObject(id: "banana_j",label: "Banana",   emoji: "🍌",
                            correctColor: Color(red: 1.0, green: 0.88, blue: 0.10),
                            correctColorName: "Yellow",
                            canvasPosition: CGPoint(x: 0.50, y: 0.44),
                            canvasSize: 28, zIndex: 2),
            ],
            moodEmoji: "🌿",
            moodTitle: "Wild & Vibrant!",
            moodMessage: "Lush greens, fiery oranges, and bright pinks make the jungle feel exciting and alive!",
            kind: .jungle
        )
    }

    // MARK: - Options per object
    static func options(for id: String, sceneKind: SceneKind) -> [ColorOption] {
        let map: [String: [ColorOption]] = [
            // GARDEN
            "sun": [
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Orange", hex: "#FF8C00", pattern: "🔶"),
                ColorOption(name: "White",  hex: "#FFF9C4", pattern: "⬜"),
                ColorOption(name: "Gold",   hex: "#FFC107", pattern: "✨"),
            ],
            "cloud1": [
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Grey",   hex: "#B0BEC5", pattern: "🩶"),
                ColorOption(name: "Pink",   hex: "#FFCCDD", pattern: "🌸"),
                ColorOption(name: "Blue",   hex: "#87CEEB", pattern: "💧"),
            ],
            "cloud2": [
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Grey",   hex: "#B0BEC5", pattern: "🩶"),
                ColorOption(name: "Pink",   hex: "#FFCCDD", pattern: "🌸"),
                ColorOption(name: "Blue",   hex: "#87CEEB", pattern: "💧"),
            ],
            "tree": [
                ColorOption(name: "Green",  hex: "#4CAF50", pattern: "🌿"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Orange", hex: "#FF7A28", pattern: "🔶"),
                ColorOption(name: "Brown",  hex: "#8B6914", pattern: "🟤"),
            ],
            "bee": [
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Orange", hex: "#FF8C00", pattern: "🔶"),
                ColorOption(name: "Black",  hex: "#333333", pattern: "⬛"),
                ColorOption(name: "White",  hex: "#FFFDE7", pattern: "⬜"),
            ],
            "cow": [
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Brown",  hex: "#795548", pattern: "🟤"),
                ColorOption(name: "Black",  hex: "#424242", pattern: "⬛"),
                ColorOption(name: "Cream",  hex: "#FFF8E1", pattern: "✨"),
            ],
            // FARM
            "barn": [
                ColorOption(name: "Red",    hex: "#C62828", pattern: "❤️"),
                ColorOption(name: "Brown",  hex: "#795548", pattern: "🟤"),
                ColorOption(name: "White",  hex: "#FAFAFA", pattern: "⬜"),
                ColorOption(name: "Orange", hex: "#FF7A28", pattern: "🔶"),
            ],
            "hay": [
                ColorOption(name: "Yellow", hex: "#E6C832", pattern: "🌟"),
                ColorOption(name: "Brown",  hex: "#A1887F", pattern: "🟤"),
                ColorOption(name: "Orange", hex: "#FF9800", pattern: "🔶"),
                ColorOption(name: "Green",  hex: "#81C784", pattern: "🌿"),
            ],
            "tractor": [
                ColorOption(name: "Green",  hex: "#2E7D32", pattern: "🌿"),
                ColorOption(name: "Red",    hex: "#C62828", pattern: "❤️"),
                ColorOption(name: "Yellow", hex: "#F9A825", pattern: "🌟"),
                ColorOption(name: "Orange", hex: "#E65100", pattern: "🔶"),
            ],
            "carrot": [
                ColorOption(name: "Orange", hex: "#F57C00", pattern: "🔶"),
                ColorOption(name: "Yellow", hex: "#FDD835", pattern: "🌟"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
                ColorOption(name: "White",  hex: "#FAFAFA", pattern: "⬜"),
            ],
            "sky_farm": [
                ColorOption(name: "Blue",   hex: "#87CEEB", pattern: "💧"),
                ColorOption(name: "Pink",   hex: "#FFB5C8", pattern: "🌸"),
                ColorOption(name: "Orange", hex: "#FF9A3C", pattern: "🔶"),
                ColorOption(name: "Purple", hex: "#C39BD3", pattern: "🟣"),
            ],
            // OCEAN
            "wave": [
                ColorOption(name: "Blue",      hex: "#1565C0", pattern: "💧"),
                ColorOption(name: "Teal",      hex: "#00897B", pattern: "🩵"),
                ColorOption(name: "Dark Blue", hex: "#0D47A1", pattern: "🔵"),
                ColorOption(name: "Green",     hex: "#26A69A", pattern: "🌿"),
            ],
            "crab": [
                ColorOption(name: "Red",    hex: "#D32F2F", pattern: "❤️"),
                ColorOption(name: "Orange", hex: "#F57C00", pattern: "🔶"),
                ColorOption(name: "Pink",   hex: "#F06292", pattern: "🌸"),
                ColorOption(name: "Brown",  hex: "#795548", pattern: "🟤"),
            ],
            "seaweed": [
                ColorOption(name: "Green",  hex: "#2E7D32", pattern: "🌿"),
                ColorOption(name: "Teal",   hex: "#00796B", pattern: "🩵"),
                ColorOption(name: "Yellow", hex: "#F9A825", pattern: "🌟"),
                ColorOption(name: "Brown",  hex: "#6D4C41", pattern: "🟤"),
            ],
            "dolphin": [
                ColorOption(name: "Blue",   hex: "#4A90D9", pattern: "💧"),
                ColorOption(name: "Grey",   hex: "#90A4AE", pattern: "🩶"),
                ColorOption(name: "White",  hex: "#ECEFF1", pattern: "⬜"),
                ColorOption(name: "Teal",   hex: "#26C6DA", pattern: "🩵"),
            ],
            "coral": [
                ColorOption(name: "Pink",   hex: "#F06292", pattern: "🌸"),
                ColorOption(name: "Orange", hex: "#FF7043", pattern: "🔶"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
                ColorOption(name: "White",  hex: "#FAFAFA", pattern: "⬜"),
            ],
            // SPACE
            "moon": [
                ColorOption(name: "Yellow", hex: "#F5E642", pattern: "🌟"),
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Grey",   hex: "#9E9E9E", pattern: "🩶"),
                ColorOption(name: "Orange", hex: "#FF9800", pattern: "🔶"),
            ],
            "rocket": [
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
                ColorOption(name: "Grey",   hex: "#9E9E9E", pattern: "🩶"),
                ColorOption(name: "Blue",   hex: "#1E88E5", pattern: "💧"),
            ],
            "planet": [
                ColorOption(name: "Orange", hex: "#E8943A", pattern: "🔶"),
                ColorOption(name: "Red",    hex: "#C62828", pattern: "❤️"),
                ColorOption(name: "Purple", hex: "#8E44AD", pattern: "🟣"),
                ColorOption(name: "Blue",   hex: "#1565C0", pattern: "💧"),
            ],
            "star": [
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "White",  hex: "#FFFDE7", pattern: "⬜"),
                ColorOption(name: "Gold",   hex: "#FFC107", pattern: "✨"),
                ColorOption(name: "Orange", hex: "#FF9800", pattern: "🔶"),
            ],
            "comet": [
                ColorOption(name: "Orange", hex: "#FF8F00", pattern: "🔶"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "White",  hex: "#F5F5F5", pattern: "⬜"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
            ],
            // JUNGLE
            "parrot": [
                ColorOption(name: "Green",  hex: "#43A047", pattern: "🌿"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
                ColorOption(name: "Blue",   hex: "#1E88E5", pattern: "💧"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
            ],
            "tiger": [
                ColorOption(name: "Orange", hex: "#EF8C12", pattern: "🔶"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Brown",  hex: "#795548", pattern: "🟤"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
            ],
            "flower_j": [
                ColorOption(name: "Pink",   hex: "#F06292", pattern: "🌸"),
                ColorOption(name: "Red",    hex: "#E53935", pattern: "❤️"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Purple", hex: "#AB47BC", pattern: "🟣"),
            ],
            "frog_j": [
                ColorOption(name: "Green",  hex: "#4CAF50", pattern: "🌿"),
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Brown",  hex: "#795548", pattern: "🟤"),
                ColorOption(name: "Blue",   hex: "#29B6F6", pattern: "💧"),
            ],
            "banana_j": [
                ColorOption(name: "Yellow", hex: "#FFD700", pattern: "🌟"),
                ColorOption(name: "Green",  hex: "#81C784", pattern: "🌿"),
                ColorOption(name: "Orange", hex: "#FF9800", pattern: "🔶"),
                ColorOption(name: "Brown",  hex: "#A1887F", pattern: "🟤"),
            ],
        ]
        return (map[id] ?? []).shuffled()
    }
}

// MARK: - Hex Color Extension

extension Color {
    init?(hex: String) {
        var h = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if h.hasPrefix("#") { h.removeFirst() }
        guard h.count == 6, let val = UInt64(h, radix: 16) else { return nil }
        let r = Double((val >> 16) & 0xFF) / 255
        let g = Double((val >> 8) & 0xFF) / 255
        let b = Double(val & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
