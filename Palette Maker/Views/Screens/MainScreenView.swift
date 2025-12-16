import PhotosUI
import SwiftUI

/// Main home screen with palette history
struct MainScreenView: View {
    @EnvironmentObject var appViewModel: AppViewModel
    @EnvironmentObject var permissionManager: PermissionManager
    @StateObject private var viewModel = MainViewModel()
    
    @State private var showPermissionPopup = false
    @State private var pendingAction: ImageSourceType?
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    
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
            
            // Loading overlay for photo
            if isLoadingPhoto {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                LoadingView(message: "Loading image...")
            }
        }
        .onAppear {
            viewModel.refreshPalettes()
            viewModel.checkPermissions()
        }
        // Handle photo selection
        .onChange(of: selectedPhotoItem) { _, newItem in
            guard let item = newItem else { return }
            loadSelectedPhoto(from: item)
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
            
            // Action buttons - PhotosPicker directly integrated
            HStack(spacing: 16) {
                SecondaryButton(title: "Take Photo", icon: "camera.fill") {
                    handleTakePhoto()
                }
                
                // Direct PhotosPicker - opens immediately without intermediate screen
                PhotosPicker(
                    selection: $selectedPhotoItem,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    HStack(spacing: 12) {
                        Image(systemName: "photo.fill")
                            .font(.system(size: 18, weight: .semibold))
                        
                        Text("Choose Photo")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(AppColors.gradient)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(ScaleButtonStyle())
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
        ScrollView(.vertical, showsIndicators: true) {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.palettes) { palette in
                    SwipeToDeleteCard(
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
                }
            }
            .padding(.vertical, 16)
        }
    }
    
    // MARK: - Photo Loading
    
    private func loadSelectedPhoto(from item: PhotosPickerItem) {
        isLoadingPhoto = true
        appViewModel.lastImageSource = .photoLibrary
        
        Task {
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        isLoadingPhoto = false
                        selectedPhotoItem = nil
                        appViewModel.navigateToResult(image: image)
                    }
                } else {
                    await MainActor.run {
                        isLoadingPhoto = false
                        selectedPhotoItem = nil
                        HapticManager.error()
                    }
                }
            } catch {
                print("Error loading image: \(error)")
                await MainActor.run {
                    isLoadingPhoto = false
                    selectedPhotoItem = nil
                    HapticManager.error()
                }
            }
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
                        // Photo picker is now directly on main screen
                        break
                    case .none:
                        break
                    }
                }
                
                pendingAction = nil
            }
        }
    }
}

// MARK: - Improved Swipe to Delete Card
/// Proper swipe-left-to-delete with red background and smooth animations
struct SwipeToDeleteCard<Content: View>: View {
    let onDelete: () -> Void
    let content: Content
    
    @State private var offset: CGFloat = 0
    @State private var isSwiping = false
    
    // Delete threshold: 50% of card width triggers deletion
    private let deleteThresholdRatio: CGFloat = 0.5
    private let deleteButtonWidth: CGFloat = 80
    
    init(onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.onDelete = onDelete
        self.content = content()
    }
    
    var body: some View {
        GeometryReader { geometry in
            let cardWidth = geometry.size.width
            let deleteThreshold = -cardWidth * deleteThresholdRatio
            
            ZStack(alignment: .trailing) {
                // Red delete background - matches card height exactly
                HStack(spacing: 0) {
                    Spacer()
                    
                    // Delete button area
                    ZStack {
                        Color.red
                        
                        VStack(spacing: 4) {
                            Image(systemName: "trash.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(.white)
                            
                            Text("Delete")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white)
                        }
                    }
                    .frame(width: max(-offset, 0))
                }
                .frame(maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                // Main content card
                content
                    .offset(x: offset)
                    .gesture(
                        DragGesture(minimumDistance: 20)
                            .onChanged { value in
                                let translation = value.translation.width
                                // Only allow swiping left (negative direction)
                                if translation < 0 {
                                    // Add resistance as user swipes further
                                    let resistance: CGFloat = 0.7
                                    offset = translation * resistance
                                    isSwiping = true
                                } else if offset < 0 {
                                    // Allow swiping back to close
                                    offset = min(0, offset + translation)
                                }
                            }
                            .onEnded { value in
                                let velocity = value.predictedEndTranslation.width
                                
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                    // Check if swipe exceeds threshold or has high velocity
                                    if offset < deleteThreshold || velocity < -500 {
                                        // Trigger delete animation - card flies off to left
                                        offset = -cardWidth
                                        
                                        // Haptic feedback and delete after animation
                                        HapticManager.mediumImpact()
                                        
                                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                            onDelete()
                                        }
                                    } else if offset < -deleteButtonWidth / 2 {
                                        // Show delete button
                                        offset = -deleteButtonWidth
                                    } else {
                                        // Reset to original position
                                        offset = 0
                                    }
                                }
                                isSwiping = false
                            }
                    )
                    .simultaneousGesture(
                        TapGesture()
                            .onEnded {
                                // Close delete button if visible
                                if offset < 0 {
                                    withAnimation(.spring(response: 0.3)) {
                                        offset = 0
                                    }
                                }
                            }
                    )
            }
        }
        .frame(height: 220) // Fixed height for palette cards
    }
}

#Preview {
    MainScreenView()
        .environmentObject(AppViewModel())
        .environmentObject(PermissionManager.shared)
}
