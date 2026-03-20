import SwiftUI
import AVFoundation

@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {

            HomeView()
                .onAppear {
                    AVCaptureDevice.requestAccess(for: .video) { granted in
                        if !granted {
                            print("Camera permission denied")
                        }
                    }
                }
        }
    }
}
