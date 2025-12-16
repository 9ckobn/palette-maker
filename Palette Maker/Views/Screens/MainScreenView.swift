import SwiftUI

/// Main home screen with palette history
struct MainScreenView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @EnvironmentObject var permissionManager: PermissionManager
    @StateObject private var viewModel = MainViewModel()
    
    @State private var showPermissionPopup = false
    @State private var pendingAction: ImageSourceType?
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top section (non-scrollable)
                topSection
                
                // Bottom section (scrollable palettes list)
                bottomSection
            }
            
            // Toast overlay
            if appViewModel.showingToast {
                VStack {
                    Spacer()
                    ToastView(message: appViewModel.toastMessage)
                        .padding(.bottom, 100)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .animation(.spring(response: 0.3), value: appViewModel.showingToast)
            }
            
            // Permission popup overlay
            if showPermissionPopup {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation {
                            showPermissionPopup = false
                        }
                    }
                
                PermissionPopupView(
                    title: permissionPopupTitle,
                    message: permissionPopupMessage,
                    onAllow: {
                        requestPermission()
                    },
                    onDeny: {
                        withAnimation {
                            showPermissionPopup = false
                        }
                    }
                )
                .transition(.scale.combined(with: .opacity))
            }
        }
        .onAppear {
            viewModel.refreshPalettes()
            viewModel.checkPermissions()
        }
    }
    
    // MARK: - Top Section
    
    private var topSection: some View {
        VStack(spacing: 24) {
            // Header with settings button
            HStack {
                Spacer()
                
                Button(action: {
                    HapticManager.lightImpact()
                    appViewModel.navigateToSettings()
                }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            
            // App icon
            ZStack {
                Circle()
                    .fill(AppColors.gradient)
                    .frame(width: 80, height: 80)
                
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundColor(.white)
            }
            .shadow(color: AppColors.primaryRed.opacity(0.3), radius: 15, x: 0, y: 8)
            
            // Info text
            VStack(spacing: 8) {
                Text("Create Color Palettes")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.primary)
                
                Text("Take or choose a photo to extract\n6 beautiful colors")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            // Action buttons
            HStack(spacing: 16) {
                SecondaryButton(title: "Take Photo", icon: "camera.fill") {
                    handleTakePhoto()
                }
                
                GradientButton(title: "Choose Photo", icon: "photo.fill") {
                    handleChoosePhoto()
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
    }
    
    // MARK: - Bottom Section
    
    private var bottomSection: some View {
        Group {
            if viewModel.hasPalettes {
                palettesList
            } else {
                EmptyStateView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private var palettesList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.palettes) { palette in
                    SwipeToDeleteContainer(
                        onDelete: {
                            withAnimation(.spring(response: 0.3)) {
                                viewModel.deletePalette(palette)
                            }
                        }
                    ) {
                        PaletteCardView(palette: palette) { hexColor in
                            if viewModel.copyColor(hexColor) {
                                appViewModel.showToast(message: "Copied \(hexColor)")
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .transition(.asymmetric(
                        insertion: .scale.combined(with: .opacity),
                        removal: .scale.combined(with: .opacity)
                    ))
                }
            }
            .padding(.vertical, 16)
        }
    }
    
    // MARK: - Permission Popup Helpers
    
    private var permissionPopupTitle: String {
        switch pendingAction {
        case .camera:
            return "Camera Access"
        case .photoLibrary:
            return "Photo Library Access"
        case .none:
            return "Permission Required"
        }
    }
    
    private var permissionPopupMessage: String {
        switch pendingAction {
        case .camera:
            return "We need access to your camera to capture photos for color extraction."
        case .photoLibrary:
            return "We need access to your photo library to select images for color extraction."
        case .none:
            return "Permission is required to continue."
        }
    }
    
    // MARK: - Actions
    
    private func handleTakePhoto() {
        if permissionManager.hasCameraPermission {
            appViewModel.navigateToCamera()
        } else if permissionManager.cameraStatus == .notDetermined {
            pendingAction = .camera
            withAnimation {
                showPermissionPopup = true
            }
        } else {
            // Permission denied - open settings
            permissionManager.openAppSettings()
        }
    }
    
    private func handleChoosePhoto() {
        if permissionManager.hasPhotoLibraryPermission {
            appViewModel.navigateToPhotoPicker()
        } else if permissionManager.photoLibraryStatus == .notDetermined {
            pendingAction = .photoLibrary
            withAnimation {
                showPermissionPopup = true
            }
        } else {
            // Permission denied - open settings
            permissionManager.openAppSettings()
        }
    }
    
    private func requestPermission() {
        Task {
            var granted = false
            
            switch pendingAction {
            case .camera:
                granted = await permissionManager.requestCameraPermission()
            case .photoLibrary:
                granted = await permissionManager.requestPhotoLibraryPermission()
            case .none:
                break
            }
            
            await MainActor.run {
                withAnimation {
                    showPermissionPopup = false
                }
                
                if granted {
                    HapticManager.success()
                    switch pendingAction {
                    case .camera:
                        appViewModel.navigateToCamera()
                    case .photoLibrary:
                        appViewModel.navigateToPhotoPicker()
                    case .none:
                        break
                    }
                }
                
                pendingAction = nil
            }
        }
    }
}

// MARK: - Swipe to Delete Container
struct SwipeToDeleteContainer<Content: View>: View {
    let onDelete: () -> Void
    let content: Content
    
    @State private var offset: CGFloat = 0
    @State private var showingDelete = false
    
    private let deleteThreshold: CGFloat = -80
    private let deleteButtonWidth: CGFloat = 80
    
    init(onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.content = content()
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete background
            HStack {
                Spacer()
                
                Button(action: {
                    HapticManager.mediumImpact()
                    withAnimation(.spring(response: 0.3)) {
                        onDelete()
                    }
                }) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: deleteButtonWidth, height: .infinity)
                }
                .frame(width: deleteButtonWidth)
                .background(Color.red)
            }
            .opacity(showingDelete ? 1 : 0)
            
            // Main content
            content
                .offset(x: offset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let translation = value.translation.width
                            if translation < 0 {
                                offset = translation
                                showingDelete = translation < deleteThreshold / 2
                            }
                        }
                        .onEnded { value in
                            withAnimation(.spring(response: 0.3)) {
                                if offset < deleteThreshold {
                                    offset = -deleteButtonWidth
                                    showingDelete = true
                                } else {
                                    offset = 0
                                    showingDelete = false
                                }
                            }
                        }
                )
                .onTapGesture {
                    if showingDelete {
                        withAnimation(.spring(response: 0.3)) {
                            offset = 0
                            showingDelete = false
                        }
                    }
                }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    MainScreenView()
        .environmentObject(AppViewModel())
        .environmentObject(PermissionManager.shared)
}
