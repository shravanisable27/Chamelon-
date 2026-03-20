import SwiftUI
import AVFoundation

enum ARMode: String, CaseIterable {
    case tap      = "Tap"
    case readRoom = "Read Room"

    var emoji: String {
        switch self {
        case .tap:      return "👆"
        case .readRoom: return "✨"
        }
    }
}

enum ColorblindType: String, CaseIterable, Identifiable {
    case none          = "Normal"
    case protanopia    = "Protanopia"
    case deuteranopia  = "Deuteranopia"
    case tritanopia    = "Tritanopia"
    case achromatopsia = "Greyscale"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .none:          return "👁️"
        case .protanopia:    return "🔴"
        case .deuteranopia:  return "🟢"
        case .tritanopia:    return "🔵"
        case .achromatopsia: return "⬛"
        }
    }
    var shortName: String {
        switch self {
        case .none:          return "My Eyes"
        case .protanopia:    return "Red-Blind"
        case .deuteranopia:  return "Green-Blind"
        case .tritanopia:    return "Blue-Blind"
        case .achromatopsia: return "No Colour"
        }
    }
    var kidExplanation: String {
        switch self {
        case .none:          return "This is what most people see."
        case .protanopia:    return "Some people can't see red well — reds look dark or brown to them."
        case .deuteranopia:  return "Some people can't see green well — greens look yellowish."
        case .tritanopia:    return "Some people can't see blue well — blues look greenish or pinkish."
        case .achromatopsia: return "Some people see everything in grey — no colours at all!"
        }
    }
}

struct ChameleonThoughtCloud: View {
    let data: ColorEmotionData
    let tintColor: UIColor
    let isMoving: Bool
    let onQuiz: () -> Void
    let onSpeak: () -> Void

    @State private var appear = false
    @State private var wiggle = false

    private var cloudTint: Color {
        tintColor == .clear
            ? Color.white.opacity(0.96)
            : Color(tintColor).opacity(0.12)
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(data.emoji)
                        .font(.system(size: 28))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(data.colorName)
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundColor(.black.opacity(0.85))
                        Text(data.emotion)
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(.black.opacity(0.5))
                    }
                    Spacer()
                    Circle()
                        .fill(Color(data.uiColor))
                        .frame(width: 28, height: 28)
                        .overlay(Circle().stroke(Color.black.opacity(0.1), lineWidth: 1.5))
                        .shadow(color: Color(data.uiColor).opacity(0.4), radius: 4, x: 0, y: 2)
                }

                Text(data.kidsDescription)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(.black.opacity(0.7))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button(action: onQuiz) {
                        HStack(spacing: 4) {
                            Text("🎮").font(.system(size: 13))
                            Text("Quiz!")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(
                            Capsule().fill(LinearGradient(
                                colors: [Color(red: 0.55, green: 0.18, blue: 0.95),
                                         Color(red: 0.35, green: 0.08, blue: 0.75)],
                                startPoint: .leading, endPoint: .trailing))
                        )
                    }
                    Button(action: onSpeak) {
                        HStack(spacing: 4) {
                            Text("🔊").font(.system(size: 13))
                            Text("Say it!")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(
                            Capsule().fill(LinearGradient(
                                colors: [Color(red: 0.08, green: 0.62, blue: 0.40),
                                         Color(red: 0.04, green: 0.42, blue: 0.26)],
                                startPoint: .leading, endPoint: .trailing))
                        )
                    }
                    Spacer()
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(cloudTint)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.65), lineWidth: 1.5)
            )
            .shadow(color: .black.opacity(0.18), radius: 12, x: 0, y: 4)
            .frame(width: 220)

            VStack(spacing: 3) {
                Circle()
                    .fill(Color.white.opacity(0.85))
                    .frame(width: 9, height: 9)
                    .shadow(color: .black.opacity(0.12), radius: 2)
                Circle()
                    .fill(Color.white.opacity(0.7))
                    .frame(width: 6, height: 6)
                Circle()
                    .fill(Color.white.opacity(0.55))
                    .frame(width: 4, height: 4)
            }
            .padding(.top, 3)
        }
        .scaleEffect(appear ? 1 : 0.6, anchor: .bottom)
        .opacity(appear ? 1 : 0)
        .rotationEffect(.degrees(wiggle ? 1.2 : -1.2))
        .animation(
            .easeInOut(duration: 1.8).repeatForever(autoreverses: true),
            value: wiggle
        )
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) { appear = true }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { wiggle = true }
        }
        .onDisappear { appear = false }
    }
}

struct ARScanView: View {
    @StateObject var viewModel            = ColorFeelViewModel()
    @StateObject var chameleonPublisher   = ChameleonPositionPublisher()
    @Environment(\.dismiss) var dismiss

    @State private var activeMode: ARMode     = .tap
    @State private var showQuiz: Bool         = false
    @State private var showColorHunt: Bool    = false
    @State private var showColorblindPanel: Bool = false
    @State private var selectedCBType: ColorblindType = .none
    @State private var huntTarget: ColorEmotionData?  = nil
    @State private var huntSuccess: Bool              = false
    @State private var isUsingFrontCamera: Bool       = false

    var body: some View {
        if #available(iOS 17.0, *) {
            ZStack {
                ARCameraView(
                    viewModel: viewModel,
                    activeMode: activeMode,
                    colorblindType: selectedCBType,
                    huntTarget: huntTarget,
                    onHuntSuccess: {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { huntSuccess = true }
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                            withAnimation { huntSuccess = false; huntTarget = nil }
                        }
                    },
                    chameleonPublisher: chameleonPublisher,
                    isUsingFrontCamera: isUsingFrontCamera
                )
                .edgesIgnoringSafeArea(.all)

                if selectedCBType != .none {
                    VStack {
                        ColorblindBadge(type: selectedCBType).padding(.top, 112)
                        Spacer()
                    }
                }
                VStack { topBar; Spacer() }

                if activeMode == .readRoom, viewModel.sceneMood == nil, let aura = viewModel.auraData {
                    VStack {
                        Spacer()
                        AuraBar(data: aura)
                            .padding(.bottom, 200)
                            .padding(.horizontal, 20)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                if activeMode == .tap,
                   let data = viewModel.currentData,
                   !chameleonPublisher.isMoving {
                    ChameleonThoughtCloud(
                        data: data,
                        tintColor: chameleonPublisher.tintColor,
                        isMoving: chameleonPublisher.isMoving,
                        onQuiz:  { withAnimation(.spring()) { showQuiz = true } },
                        onSpeak: { viewModel.speak(text: "\(data.colorName). \(data.kidsDescription)") }
                    )

                    .position(x: chameleonPublisher.screenPosition.x,
                              y: chameleonPublisher.screenPosition.y)
                    .transition(
                        .asymmetric(
                            insertion: .scale(scale: 0.7, anchor: .bottom).combined(with: .opacity),
                            removal:   .scale(scale: 0.5, anchor: .bottom).combined(with: .opacity)
                        )
                    )
                    .animation(.spring(response: 0.42, dampingFraction: 0.68),
                               value: chameleonPublisher.screenPosition)
                    .zIndex(8)
                }

                if activeMode == .readRoom, let mood = viewModel.sceneMood {
                    VStack {
                        Spacer()
                        SceneMoodCard(mood: mood) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { viewModel.sceneMood = nil }
                        }
                        .padding(.bottom, 128)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(response: 0.5, dampingFraction: 0.75), value: viewModel.sceneMood != nil)
                    .zIndex(9)
                }

                if huntSuccess {
                    HuntSuccessBanner()
                        .transition(.scale.combined(with: .opacity))
                        .zIndex(12)
                }

                VStack { Spacer(); bottomBar }

                if showQuiz, let data = viewModel.currentData {
                    ColorQuizView(data: data) { withAnimation { showQuiz = false } }
                        .transition(.opacity).zIndex(10)
                }

                if showColorHunt {
                    VStack {
                        Spacer()
                        ColorHuntSetupView(
                            onStart: { target in
                                huntTarget    = target
                                showColorHunt = false
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            },
                            onCancel: { showColorHunt = false }
                        )
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(11)
                }

                if showColorblindPanel {
                    VStack(spacing: 0) {
                        HStack {
                            Spacer()
                            ColorblindDropdownMenu(
                                selected: $selectedCBType,
                                onClose: { withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { showColorblindPanel = false } }
                            )
                            .padding(.trailing, 12)
                        }
                        .padding(.top, 100)
                        Spacer()
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.92, anchor: .topTrailing)))
                    .zIndex(11)
                }
            }
            .navigationBarHidden(true)
            .onChange(of: activeMode) { _, _ in
                viewModel.currentData    = nil
                viewModel.sceneMood      = nil
                showColorHunt            = false
                showColorblindPanel      = false
            }
        } else {
        }
    }

    var topBar: some View {
        HStack(spacing: 10) {
            Button(action: { dismiss() }) {
                ZStack {
                    Circle().fill(.ultraThinMaterial).frame(width: 40, height: 40)
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                }
            }

            Spacer()

            if viewModel.currentData == nil && viewModel.sceneMood == nil && huntTarget == nil {
                Text(activeMode == .tap ? "👆 Tap anything!" : "✨ Point at a scene!")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.ultraThinMaterial).cornerRadius(16)
                    .transition(.opacity.combined(with: .scale))
            }

            if let target = huntTarget, !huntSuccess {
                HStack(spacing: 6) {
                    Text("🔍 Find:")
                        .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(.white.opacity(0.75))
                    ZStack {
                        Circle().fill(Color(target.uiColor)).frame(width: 22, height: 22)
                            .overlay(Circle().stroke(.white.opacity(0.5), lineWidth: 1.5))
                        Text(target.emoji).font(.system(size: 11))
                    }
                    Text(target.colorName)
                        .font(.system(size: 13, weight: .black, design: .rounded)).foregroundColor(.white)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Capsule().fill(Color(target.uiColor).opacity(0.85)))
                .transition(.scale.combined(with: .opacity))
            }

            Spacer()

            Button(action: {
                isUsingFrontCamera.toggle()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }) {
                ZStack {
                    Circle()
                        .fill(isUsingFrontCamera
                              ? AnyShapeStyle(LinearGradient(colors: [Color(red: 0.2, green: 0.5, blue: 1.0), Color(red: 0.1, green: 0.3, blue: 0.9)], startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(Color.white.opacity(0.2)))
                        .frame(width: 40, height: 40)
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                }
            }

            Button(action: {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    showColorblindPanel.toggle()
                    showColorHunt = false
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                ColorSoundEngine.shared.playFilterToggle()
            }) {
                ZStack {
                    Circle()
                        .fill(selectedCBType != .none
                              ? AnyShapeStyle(LinearGradient(colors: [Color(red: 0.95, green: 0.6, blue: 0.1), Color(red: 0.85, green: 0.3, blue: 0.05)], startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(Color.white.opacity(0.2)))
                        .frame(width: 40, height: 40)
                    Text(selectedCBType.emoji).font(.system(size: 18))
                }
            }
        }
        .padding(.top, 54)
        .padding(.horizontal, 16)
    }

    var bottomBar: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                if activeMode == .readRoom {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        viewModel.readTheRoom()
                    }) {
                        HStack(spacing: 8) {
                            if viewModel.isReadingRoom {
                                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)).scaleEffect(0.8)
                                Text("Reading...").font(.system(size: 15, weight: .black, design: .rounded)).foregroundColor(.white)
                            } else {
                                Image(systemName: "sparkles").font(.system(size: 15, weight: .bold))
                                Text("Scan the Room!").font(.system(size: 15, weight: .black, design: .rounded))
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(LinearGradient(
                            colors: [Color(red: 0.58, green: 0.18, blue: 0.98), Color(red: 0.38, green: 0.08, blue: 0.78)],
                            startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(20)
                        .shadow(color: Color(red: 0.48, green: 0.08, blue: 0.88).opacity(0.5), radius: 12, x: 0, y: 4)
                    }
                    .disabled(viewModel.isReadingRoom)

                } else {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            showColorHunt.toggle()
                            showColorblindPanel = false
                        }
                    }) {
                        HStack(spacing: 8) {
                            Text(huntTarget == nil ? "🎯" : "🔍").font(.system(size: 18))
                            Text(huntTarget == nil ? "Colour Hunt!" : "Hunting \(huntTarget!.colorName)…")
                                .font(.system(size: 15, weight: .black, design: .rounded))
                                .foregroundColor(.white).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(
                            huntTarget != nil
                                ? AnyShapeStyle(LinearGradient(
                                    colors: [Color(huntTarget!.uiColor), Color(huntTarget!.uiColor).opacity(0.72)],
                                    startPoint: .leading, endPoint: .trailing))
                                : AnyShapeStyle(LinearGradient(
                                    colors: [Color(red: 0.1, green: 0.68, blue: 0.42), Color(red: 0.05, green: 0.45, blue: 0.28)],
                                    startPoint: .leading, endPoint: .trailing))
                        )
                        .cornerRadius(20)
                        .shadow(color: Color(red: 0.1, green: 0.58, blue: 0.38).opacity(0.45), radius: 12, x: 0, y: 4)
                    }

                    if huntTarget != nil {
                        Button(action: { withAnimation { huntTarget = nil; huntSuccess = false } }) {
                            Image(systemName: "xmark").font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 52, height: 52)
                                .background(Circle().fill(Color.white.opacity(0.22)))
                        }
                    }
                }
            }
            .padding(.horizontal, 16)

            ModeSwitcher(activeMode: $activeMode)
                .padding(.horizontal, 16)
                .padding(.bottom, 34)
        }
        .background(
            LinearGradient(colors: [Color.clear, Color.black.opacity(0.58)],
                           startPoint: .top, endPoint: .bottom).ignoresSafeArea()
        )
    }
}

struct ModeSwitcher: View {
    @Binding var activeMode: ARMode

    var body: some View {
        HStack(spacing: 0) {
            ForEach(ARMode.allCases, id: \.self) { mode in
                Button(action: {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) { activeMode = mode }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }) {
                    HStack(spacing: 7) {
                        Text(mode.emoji).font(.system(size: 18))
                        Text(mode.rawValue)
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundColor(activeMode == mode ? .black : .white)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(Group {
                        if activeMode == mode {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.white)
                                .shadow(color: .black.opacity(0.12), radius: 8, x: 0, y: 2)
                        }
                    })
                }
            }
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.15))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.22), lineWidth: 1))
        )
    }
}

struct ColorblindDropdownMenu: View {
    @Binding var selected: ColorblindType
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: 10) {
            HStack(spacing: 8) {
                Text("👁️ View As")
                    .font(.system(size: 13, weight: .black, design: .rounded)).foregroundColor(.white)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold)).foregroundColor(.white.opacity(0.7))
                        .padding(6).background(Circle().fill(Color.white.opacity(0.18)))
                }
            }
            .padding(.horizontal, 14).padding(.top, 12)

            VStack(spacing: 6) {
                ForEach(ColorblindType.allCases) { type in
                    Button(action: {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selected = type }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onClose()
                    }) {
                        HStack(spacing: 8) {
                            Text(type.emoji).font(.system(size: 16))
                            Text(type.shortName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(selected == type ? .black : .white)
                            Spacer()
                            if selected == type {
                                Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundColor(.black)
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(selected == type ? Color.white : Color.white.opacity(0.1)))
                    }
                }
            }
            .padding(.horizontal, 10).padding(.bottom, 12)
        }
        .frame(width: 200)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(red: 0.08, green: 0.08, blue: 0.20).opacity(0.75)))
        )
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.18), lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 18, x: 0, y: 8)
    }
}

struct ColorblindBadge: View {
    let type: ColorblindType
    var body: some View {
        HStack(spacing: 6) {
            Text(type.emoji).font(.system(size: 13))
            Text("Viewing as: \(type.shortName)")
                .font(.system(size: 12, weight: .black, design: .rounded)).foregroundColor(.white)
        }
        .padding(.horizontal, 14).padding(.vertical, 7)
        .background(Capsule().fill(Color(red: 0.90, green: 0.45, blue: 0.05).opacity(0.94))
            .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 2))
    }
}

struct ColorHuntSetupView: View {
    let onStart: (ColorEmotionData) -> Void
    let onCancel: () -> Void

    let huntableColors: [ColorEmotionData] = ColorIntelligence.knownColors.filter {
        ["Red","Orange","Yellow","Green","Blue","Purple","Pink","Brown","White","Black"].contains($0.colorName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.4))
                .frame(width: 40, height: 5).frame(maxWidth: .infinity)
                .padding(.top, 12).padding(.bottom, 16)

            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("🎯 Colour Hunt!")
                        .font(.system(size: 19, weight: .black, design: .rounded)).foregroundColor(.white)
                    Text("Pick a colour — then go find it!")
                        .font(.system(size: 12, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.7))
                }
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundColor(.white.opacity(0.7))
                        .padding(10).background(Circle().fill(Color.white.opacity(0.18)))
                }
            }
            .padding(.horizontal, 20)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(huntableColors, id: \.colorName) { colorData in
                    Button(action: { onStart(colorData) }) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().fill(Color(colorData.uiColor)).frame(width: 46, height: 46)
                                    .overlay(Circle().stroke(Color.white.opacity(0.4), lineWidth: 2))
                                    .shadow(color: Color(colorData.uiColor).opacity(0.5), radius: 6, x: 0, y: 2)
                                Text(colorData.emoji).font(.system(size: 22))
                            }
                            Text(colorData.colorName)
                                .font(.system(size: 12, weight: .black, design: .rounded)).foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.12))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.2), lineWidth: 1)))
                    }
                    .buttonStyle(BounceButtonStyle())
                }
            }
            .padding(.horizontal, 16).padding(.top, 14).padding(.bottom, 28)
        }
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.04, green: 0.30, blue: 0.16), Color(red: 0.02, green: 0.16, blue: 0.08)],
                    startPoint: .top, endPoint: .bottom))
                .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.ultraThinMaterial).opacity(0.25))
        )
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.15), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.4), radius: 24, x: 0, y: -8)
        .padding(.horizontal, 12)
    }
}

struct HuntSuccessBanner: View {
    @State private var bounce = false
    var body: some View {
        VStack(spacing: 10) {
            Text("🎉").font(.system(size: 64))
                .scaleEffect(bounce ? 1.15 : 1.0)
                .animation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true), value: bounce)
            Text("You found it!")
                .font(.system(size: 26, weight: .black, design: .rounded)).foregroundColor(.white)
            Text("Amazing colour detective! 🔍")
                .font(.system(size: 16, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.85))
        }
        .padding(36)
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(red: 0.12, green: 0.68, blue: 0.42), Color(red: 0.05, green: 0.42, blue: 0.24)],
                    startPoint: .topLeading, endPoint: .bottomTrailing))
                .shadow(color: Color(red: 0.1, green: 0.6, blue: 0.38).opacity(0.5), radius: 28, x: 0, y: 8)
        )
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.2), lineWidth: 1.5))
        .padding(.horizontal, 40)
        .onAppear { bounce = true }
    }
}

struct SceneMoodCard: View {
    let mood: SceneMood
    let onDismiss: () -> Void
    var moodColor: Color { Color(mood.backgroundTint) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.4))
                .frame(width: 40, height: 5).frame(maxWidth: .infinity)
                .padding(.top, 12).padding(.bottom, 16)

            HStack(spacing: 14) {
                Text(mood.emoji).font(.system(size: 52))
                VStack(alignment: .leading, spacing: 4) {
                    Text("This place feels...")
                        .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.78))
                    Text(mood.moodName)
                        .font(.system(size: 24, weight: .black, design: .rounded)).foregroundColor(.white)
                        .lineLimit(2).minimumScaleFactor(0.8)
                }
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .bold)).foregroundColor(.white.opacity(0.8))
                        .padding(10).background(Circle().fill(Color.white.opacity(0.2)))
                }
            }
            .padding(.horizontal, 20)

            Text(mood.kidsSummary)
                .font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(.white)
                .padding(.horizontal, 20).padding(.top, 14)

            Text(mood.kidsExplanation)
                .font(.system(size: 14, weight: .medium, design: .rounded)).foregroundColor(.white.opacity(0.90))
                .lineSpacing(3).padding(.horizontal, 20).padding(.top, 8)
                .fixedSize(horizontal: false, vertical: true)

            if !mood.dominantColors.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Colours spotted:")
                        .font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(.white.opacity(0.65))
                        .padding(.horizontal, 20)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(mood.dominantColors, id: \.self) { name in
                                Text(name)
                                    .font(.system(size: 12, weight: .black, design: .rounded)).foregroundColor(.white)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(Capsule().fill(Color.white.opacity(0.22)))
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .padding(.top, 14)
            }
            Spacer(minLength: 28)
        }
        .background(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(LinearGradient(colors: [moodColor, moodColor.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).fill(.ultraThinMaterial).opacity(0.25))
        )
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).stroke(Color.white.opacity(0.2), lineWidth: 1.5))
        .shadow(color: moodColor.opacity(0.45), radius: 24, x: 0, y: -6)
        .padding(.horizontal, 12)
    }
}

struct AuraBar: View {
    let data: ColorEmotionData
    var auraColor: Color { Color(data.uiColor).opacity(0.22) }

    var body: some View {
        HStack(spacing: 14) {
            Text(data.emoji).font(.system(size: 36))
            VStack(alignment: .leading, spacing: 3) {
                Text(data.emotion.uppercased())
                    .font(.system(size: 18, weight: .black, design: .rounded)).foregroundColor(.white)
                Text("This is \(data.colorName)")
                    .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(.white.opacity(0.85))
            }
            Spacer()
            Circle().fill(Color(data.uiColor)).frame(width: 36, height: 36)
                .overlay(Circle().stroke(.white.opacity(0.5), lineWidth: 2))
                .shadow(color: Color(data.uiColor).opacity(0.5), radius: 6, x: 0, y: 2)
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(auraColor))
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.18), lineWidth: 1.5))
        .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 6)
    }
}
