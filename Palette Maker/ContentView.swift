//
//  ContentView.swift
//  Palette Maker
//
//  Created by Anton on 16.12.2025.
//

import SwiftUI

/// Root content view with navigation
struct ContentView: View {
    @StateObject private var appViewModel = AppViewModel()
    @StateObject private var permissionManager = PermissionManager.shared
    
    var body: some View {
        ZStack {
            Group {
                switch appViewModel.currentScreen {
                case .splash:
                    SplashScreenView()
                        .transition(.opacity)
                    
                case .onboarding:
                    OnboardingView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))
                    
                case .permissionRequest:
                    PermissionRequestView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))
                    
                case .main:
                    MainScreenView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .opacity
                        ))
                    
                case .camera:
                    CameraView()
                        .transition(.move(edge: .bottom))
                    
                case .photoPicker:
                    PhotoPickerModal()
                        .transition(.move(edge: .bottom))
                    
                case .result(let image):
                    ResultScreenView(image: image)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .leading)
                        ))
                    
                case .settings:
                    SettingsView()
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing),
                            removal: .move(edge: .trailing)
                        ))
                }
            }
            .animation(.easeInOut(duration: 0.35), value: appViewModel.currentScreen)
        }
        .environmentObject(appViewModel)
        .environmentObject(permissionManager)
        .onAppear {
            appViewModel.determineInitialScreen()
        }
    }
}

#Preview {
    ContentView()
}
