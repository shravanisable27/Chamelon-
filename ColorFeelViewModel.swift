import SwiftUI
import AVFoundation
import UIKit

@MainActor
class ColorFeelViewModel: ObservableObject {
    @Published var currentData: ColorEmotionData?

    
    @Published var auraData: ColorEmotionData?


    @Published var sceneMood: SceneMood?
    @Published var isReadingRoom: Bool = false

    private var auraPaused = false


    var scanSceneHandler: (() -> Void)?

    private let synthesizer = AVSpeechSynthesizer()
    private let hapticGen = UIImpactFeedbackGenerator(style: .medium)


    func robotDidArrive(at data: ColorEmotionData) {
        withAnimation(.easeOut(duration: 0.25)) { sceneMood = nil }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            self.currentData = data
        }
        auraPaused = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
            self?.auraPaused = false
        }
        triggerHaptics()
        speak(text: "\(data.colorName)! \(data.emotion) \(data.kidsDescription)")
    }


    func auraDidUpdate(data: ColorEmotionData) {
        guard !auraPaused else { return }
        guard data.colorName != auraData?.colorName else { return }
        withAnimation(.easeInOut(duration: 0.5)) {
            self.auraData = data
        }
    }

    func readTheRoom() {
        guard !isReadingRoom else { return }
        withAnimation { isReadingRoom = true }
        withAnimation(.easeOut(duration: 0.2)) {
            currentData = nil
            sceneMood = nil
        }
        triggerHaptics()
        scanSceneHandler?()
    }

    func sceneDidRead(_ mood: SceneMood) {
        withAnimation(.spring(response: 0.5, dampingFraction: 0.72)) {
            isReadingRoom = false
            sceneMood = mood
        }
        speak(text: "\(mood.moodName)! \(mood.kidsSummary) \(mood.kidsExplanation)")
    }
    
    func speak(text: String) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = 0.45
        utterance.pitchMultiplier = 1.3
        synthesizer.speak(utterance)
    }
    
    func triggerHaptics() {
        hapticGen.impactOccurred()
    }
}
