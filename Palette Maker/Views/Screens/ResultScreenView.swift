import SwiftUI

/// Result screen showing extracted palette
struct ResultScreenView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @StateObject private var viewModel: ResultViewModel
    
    init(image: UIImage) {
        _viewModel = StateObject(wrappedValue: ResultViewModel(image: image))
    }
    
    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Image display
                imageSection
                
                // Palette section
                paletteSection
                
                // Action buttons
                actionButtons
            }
            
            // Loading overlay
            if viewModel.isExtracting {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                
                LoadingView(message: "Extracting colors...")
                    .transition(.scale.combined(with: .opacity))
            }
            
            // Toast
            if appViewModel.showingToast {
                VStack {
                    Spacer()
                    ToastView(message: appViewModel.toastMessage)
                        .padding(.bottom, 120)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(response: 0.3), value: appViewModel.showingToast)
            }
        }
        .task {
            await viewModel.extractColors()
        }
    }
    
    // MARK: - Image Section
    
    private var imageSection: some View {
        GeometryReader { geometry in
            Image(uiImage: viewModel.image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
        }
        .frame(maxHeight: .infinity)
    }
    
    // MARK: - Palette Section
    
    private var paletteSection: some View {
        VStack(spacing: 16) {
            if !viewModel.extractedColors.isEmpty {
                ColorPaletteView(colors: viewModel.extractedColors) { hexColor in
                    if viewModel.copyColor(hexColor) {
                        appViewModel.showToast(message: "Copied \(hexColor)")
                    }
                }
            } else if !viewModel.isExtracting {
                // Placeholder while loading
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(.systemGray5))
                    .frame(height: 120)
                    .overlay(
                        ProgressView()
                    )
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
    
    // MARK: - Action Buttons
    
    private var actionButtons: some View {
        HStack(spacing: 16) {
            SecondaryButton(title: "New Palette", icon: "arrow.clockwise") {
                appViewModel.openNewPalette()
            }
            
            GradientButton(title: "Save Palette", icon: "square.and.arrow.down") {
                viewModel.savePalette()
                appViewModel.navigateToMain()
            }
            .disabled(viewModel.extractedColors.isEmpty)
            .opacity(viewModel.extractedColors.isEmpty ? 0.6 : 1.0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 20)
        .background(Color(.systemBackground))
    }
}

#Preview {
    ResultScreenView(image: UIImage(systemName: "photo.fill")!)
        .environmentObject(AppViewModel())
}
