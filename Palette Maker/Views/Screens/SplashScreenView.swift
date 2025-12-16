import SwiftUI

/// Splash screen with app logo and loading animation
struct SplashScreenView: View {
    @State private var isAnimating = false
    @State private var logoScale: CGFloat = 0.8
    @State private var logoOpacity: Double = 0
    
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
                
                // Loading indicator
                ProgressView()
                    .scaleEffect(1.0)
                    .tint(AppColors.primaryOrange)
                    .padding(.top, 40)
                    .opacity(logoOpacity)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.8)) {
                logoScale = 1.0
                logoOpacity = 1.0
            }
            
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                isAnimating = true
            }
        }
    }
}

#Preview {
    SplashScreenView()
}
