import SwiftUI

/// Splash screen with app logo and progress bar animation
struct SplashScreenView: View {
    @State private var isAnimating = false
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    @State private var progress: CGFloat = 0
    
    // Loading duration passed from parent (synced with AppViewModel)
    let duration: Double
    
    init(duration: Double = Double.random(in: 1...5)) {
        self.duration = duration
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    AppColors.primaryRed.opacity(0.1),
                    AppColors.primaryOrange.opacity(0.1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 30) {
                // App logo/icon
                ZStack {
                    // Outer glow
                    Circle()
                        .fill(AppColors.gradient)
                        .frame(width: 140, height: 140)
                        .blur(radius: isAnimating ? 30 : 20)
                        .opacity(0.6)
                    
                    // Main icon container
                    ZStack {
                        Circle()
                            .fill(AppColors.gradient)
                            .frame(width: 120, height: 120)
                        
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 50, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .shadow(color: AppColors.primaryRed.opacity(0.3), radius: 20, x: 0, y: 10)
                }
                .scaleEffect(logoScale)
                .opacity(logoOpacity)
                
                // App name
                VStack(spacing: 8) {
                    Text("Palette Maker")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(AppColors.gradient)
                    
                    Text("Extract beautiful colors")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .opacity(logoOpacity)
                
                // Progress bar instead of spinner
                VStack(spacing: 12) {
                    // Progress bar container
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            // Background track
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.systemGray5))
                                .frame(height: 12)
                            
                            // Animated progress fill with gradient
                            RoundedRectangle(cornerRadius: 6)
                                .fill(AppColors.gradient)
                                .frame(width: geometry.size.width * progress, height: 12)
                        }
                    }
                    .frame(height: 12)
                    .frame(width: 200)
                    
                    // Percentage text
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
                .opacity(logoOpacity)
            }
        }
        .onAppear {
            // Animate logo appearance
            withAnimation(.easeOut(duration: 0.8)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            // Glow animation
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
            
            // Animate progress bar from 0 to 100%
            withAnimation(.linear(duration: duration)) {
                progress = 1.0
            }
        }
    }
}

#Preview {
    SplashScreenView(duration: 3.0)
}
