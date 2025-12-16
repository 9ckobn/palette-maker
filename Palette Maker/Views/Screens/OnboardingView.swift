import SwiftUI

/// Onboarding screen shown on first app launch
struct OnboardingView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    
    var body: some View {
        ZStack {
            // Background
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                Spacer()
                
                // Hero section
                VStack(spacing: 32) {
                    // App icon
                    ZStack {
                        Circle()
                            .fill(AppColors.gradient)
                            .frame(width: 120, height: 120)
                        
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: 50, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .shadow(color: AppColors.primaryRed.opacity(0.3), radius: 20, x: 0, y: 10)
                    
                    // Welcome text
                    VStack(spacing: 16) {
                        Text("Welcome to\nPalette Maker")
                            .font(.system(size: 32, weight: .bold))
                            .multilineTextAlignment(.center)
                            .foregroundColor(.primary)
                        
                        Text("Extract stunning color palettes from any photo. Perfect for designers, artists, and color enthusiasts.")
                            .font(.system(size: 16))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                            .padding(.horizontal, 20)
                    }
                    
                    // Features
                    VStack(spacing: 16) {
                        FeatureRow(
                            icon: "camera.fill",
                            title: "Capture",
                            description: "Take photos with your camera"
                        )
                        
                        FeatureRow(
                            icon: "photo.fill",
                            title: "Import",
                            description: "Choose from your photo library"
                        )
                        
                        FeatureRow(
                            icon: "swatchpalette.fill",
                            title: "Extract",
                            description: "Get 6 dominant colors instantly"
                        )
                    }
                    .padding(.top, 16)
                }
                
                Spacer()
                
                // Bottom section
                VStack(spacing: 20) {
                    // Legal links
                    HStack(spacing: 24) {
                        LinkButton(title: "Privacy Policy") {
                            openURL("https://example.com/privacy")
                        }
                        
                        LinkButton(title: "Terms of Service") {
                            openURL("https://example.com/terms")
                        }
                    }
                    
                    // Continue button
                    GradientButton(title: "Continue", icon: "arrow.right") {
                        appViewModel.completeOnboarding()
                    }
                    .padding(.horizontal, 24)
                }
                .padding(.bottom, 40)
            }
        }
    }
    
    private func openURL(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        UIApplication.shared.open(url)
    }
}

/// Feature row for onboarding
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(AppColors.gradient.opacity(0.15))
                    .frame(width: 48, height: 48)
                
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(AppColors.gradient)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 32)
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppViewModel())
}
