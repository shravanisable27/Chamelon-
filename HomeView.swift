import SwiftUI

struct HomeView: View {
    
    @Environment(\.horizontalSizeClass) private var sizeClass
    
    private var isPad: Bool { sizeClass == .regular }
    
    @State private var chameleonScale: CGFloat = 0.8
    @State private var chameleonOffset: CGFloat = 20
    @State private var titleOpacity: Double = 0
    @State private var cardsOffset: CGFloat = 60
    @State private var cardsOpacity: Double = 0
    @State private var chameleonEyeScale: CGFloat = 1.0
    
    var body: some View {
        NavigationStack {
            ZStack {
    
                LinearGradient(
                    colors: [
                        Color(red: 0.95, green: 0.97, blue: 1.0),
                        Color(red: 0.87, green: 0.96, blue: 0.93)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                Circle()
                    .fill(Color(red: 1.0, green: 0.88, blue: 0.55).opacity(0.35))
                    .frame(width: 220, height: 220)
                    .offset(x: -120, y: -320)
                    .blur(radius: 30)
                
                Circle()
                    .fill(Color(red: 0.55, green: 0.88, blue: 0.78).opacity(0.4))
                    .frame(width: 180, height: 180)
                    .offset(x: 130, y: -260)
                    .blur(radius: 25)
                
                Circle()
                    .fill(Color(red: 0.85, green: 0.72, blue: 1.0).opacity(0.3))
                    .frame(width: 200, height: 200)
                    .offset(x: 140, y: 300)
                    .blur(radius: 35)

                VStack(spacing: 0) {
                    
                    Spacer(minLength: 20)

                    ZStack {

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(red: 0.4, green: 0.85, blue: 0.6).opacity(0.4),
                                        Color.clear
                                    ],
                                    center: .center,
                                    startRadius: 10,
                                    endRadius: isPad ? 140 : 90
                                )
                            )
                            .frame(
                                width: isPad ? 280 : 180,
                                height: isPad ? 280 : 180
                            )

                        Image("chameleon")
                            .resizable()
                            .scaledToFit()
                            .frame(
                                width: isPad ? 460 : 300,
                                height: isPad ? 460 : 300
                            )
                            .scaleEffect(chameleonScale)
                            .offset(y: chameleonOffset)
                            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 6)
                            .onAppear {
                                withAnimation(.spring(response: 0.7, dampingFraction: 0.5).delay(0.1)) {
                                    chameleonScale = 1.0
                                    chameleonOffset = 0
                                }
                                withAnimation(
                                    .easeInOut(duration: 2.2)
                                    .repeatForever(autoreverses: true)
                                    .delay(0.8)
                                ) {
                                    chameleonEyeScale = 1.06
                                }
                            }
                            .scaleEffect(y: chameleonEyeScale, anchor: .bottom)
                    }
                    .padding(.bottom, isPad ? -70 : -50)

                    VStack(spacing: isPad ? 8 : 4) {
                        Text("Camo!")
                            .font(.system(size: isPad ? 76 : 52, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.2, green: 0.72, blue: 0.55),
                                        Color(red: 0.27, green: 0.52, blue: 0.96)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .shadow(color: Color(red: 0.2, green: 0.72, blue: 0.55).opacity(0.25), radius: 6, x: 0, y: 3)
                        
                        Text("Point. Scan. Feel the Color! 🎨")
                            .font(.system(size: isPad ? 22 : 16, weight: .semibold, design: .rounded))
                            .foregroundColor(Color(red: 0.35, green: 0.45, blue: 0.5))
                            .multilineTextAlignment(.center)
                    }
                    .opacity(titleOpacity)
                    .onAppear {
                        withAnimation(.easeOut(duration: 0.6).delay(0.4)) {
                            titleOpacity = 1.0
                        }
                    }
                    
                    Spacer(minLength: isPad ? 40 : 28)
                
                    VStack(spacing: isPad ? 24 : 16) {

                        NavigationLink(destination: ARScanView()) {
                            HomeCard(
                                icon: "camera.viewfinder",
                                title: "Color Scanner",
                                subtitle: "Point at anything & discover its feeling!",
                                gradient: [
                                    Color(red: 0.18, green: 0.78, blue: 0.62),
                                    Color(red: 0.12, green: 0.58, blue: 0.88)
                                ],
                                badgeEmoji: "🔍",
                                isPad: isPad
                            )
                        }
                        .buttonStyle(BounceButtonStyle())

                        NavigationLink(destination: LearnAndPlayView()) {
                            HomeCard(
                                icon: "star.fill",
                                title: "Color Quizzes",
                                subtitle: "Play games & learn about colors!",
                                gradient: [
                                    Color(red: 1.0, green: 0.6, blue: 0.2),
                                    Color(red: 1.0, green: 0.35, blue: 0.55)
                                ],
                                badgeEmoji: "⭐️",
                                isPad: isPad
                            )
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                    .padding(.horizontal, isPad ? 0 : 24)
                    .frame(maxWidth: isPad ? 680 : .infinity)
                    .offset(y: cardsOffset)
                    .opacity(cardsOpacity)
                    .onAppear {
                        withAnimation(.spring(response: 0.65, dampingFraction: 0.7).delay(0.5)) {
                            cardsOffset = 0
                            cardsOpacity = 1.0
                        }
                    }
                    
                    Spacer(minLength: 30)
                    Text("🌈 Every color has a story!")
                        .font(.system(size: isPad ? 18 : 13, weight: .medium, design: .rounded))
                        .foregroundColor(Color(red: 0.5, green: 0.6, blue: 0.65))
                        .opacity(cardsOpacity)
                    
                    Spacer(minLength: 20)
                }
            }
            .navigationBarHidden(true)
        }
    }
}

struct HomeCard: View {
    let icon: String
    let title: String
    let subtitle: String
    let gradient: [Color]
    let badgeEmoji: String
    var isPad: Bool = false
    
    var body: some View {
        HStack(spacing: isPad ? 28 : 18) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.25))
                    .frame(
                        width: isPad ? 96 : 64,
                        height: isPad ? 96 : 64
                    )
                
                Image(systemName: icon)
                    .font(.system(size: isPad ? 42 : 28, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: isPad ? 8 : 4) {
                Text(title)
                    .font(.system(size: isPad ? 32 : 22, weight: .black, design: .rounded))
                    .foregroundColor(.white)
                
                Text(subtitle)
                    .font(.system(size: isPad ? 18 : 13, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
            }
            
            Spacer()
            
            VStack(spacing: isPad ? 8 : 4) {
                Text(badgeEmoji)
                    .font(.system(size: isPad ? 32 : 22))
                Image(systemName: "chevron.right")
                    .font(.system(size: isPad ? 20 : 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, isPad ? 32 : 20)
        .padding(.vertical, isPad ? 30 : 20)
        .background(
            LinearGradient(
                colors: gradient,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: isPad ? 32 : 24, style: .continuous))
        .shadow(
            color: gradient.first?.opacity(0.45) ?? .clear,
            radius: isPad ? 20 : 14,
            x: 0,
            y: isPad ? 10 : 6
        )
        .overlay(
            RoundedRectangle(cornerRadius: isPad ? 32 : 24, style: .continuous)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
    }
}

struct BounceButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

#Preview {
    HomeView()
}
