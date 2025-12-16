import Combine
import SwiftUI

/// Main app navigation coordinator
@MainActor
final class AppViewModel: ObservableObject {
    @Published var currentScreen: AppScreen = .splash
    @Published var lastImageSource: ImageSourceType = .camera
    @Published var showingToast: Bool = false
    @Published var toastMessage: String = ""
    
    private let permissionManager: PermissionManager
    private let persistenceManager: PersistenceManager
    
    init(
        permissionManager: PermissionManager = .shared,
        persistenceManager: PersistenceManager = .shared
    ) {
        self.permissionManager = permissionManager
        self.persistenceManager = persistenceManager
    }
    
    /// Determines the initial screen after splash
    func determineInitialScreen() {
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000) // 1.5 second splash
            
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.5)) {
                    if !persistenceManager.hasSeenOnboarding {
                        currentScreen = .onboarding
                    } else if !permissionManager.hasAnyPermission {
                        currentScreen = .permissionRequest
                    } else {
                        currentScreen = .main
                    }
                }
            }
        }
    }
    
    /// Called when user completes onboarding
    func completeOnboarding() {
        persistenceManager.completeOnboarding()
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .permissionRequest
        }
    }
    
    /// Navigates to main screen
    func navigateToMain() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .main
        }
    }
    
    /// Navigates to camera screen
    func navigateToCamera() {
        lastImageSource = .camera
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .camera
        }
    }
    
    /// Navigates to photo picker
    func navigateToPhotoPicker() {
        lastImageSource = .photoLibrary
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .photoPicker
        }
    }
    
    /// Navigates to result screen with captured/selected image
    func navigateToResult(image: UIImage) {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .result(image: image)
        }
    }
    
    /// Navigates to settings screen
    func navigateToSettings() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .settings
        }
    }
    
    /// Navigates back to main screen
    func navigateBack() {
        withAnimation(.easeInOut(duration: 0.3)) {
            currentScreen = .main
        }
    }
    
    /// Opens new palette creation using last used method
    func openNewPalette() {
        switch lastImageSource {
        case .camera:
            if permissionManager.hasCameraPermission {
                navigateToCamera()
            } else {
                navigateToPhotoPicker()
            }
        case .photoLibrary:
            if permissionManager.hasPhotoLibraryPermission {
                navigateToPhotoPicker()
            } else {
                navigateToCamera()
            }
        }
    }
    
    /// Shows a toast message
    func showToast(message: String) {
        toastMessage = message
        withAnimation(.spring(response: 0.3)) {
            showingToast = true
        }
        
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            await MainActor.run {
                withAnimation(.spring(response: 0.3)) {
                    showingToast = false
                }
            }
        }
    }
}
