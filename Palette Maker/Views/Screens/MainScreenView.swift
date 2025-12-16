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
            // Reset PhotosPicker state when main screen appears
            selectedPhotoItem = nil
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
                
                // PhotosPicker - same structure as Take Photo button
                // Both buttons in same HStack for identical animation behavior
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
                    SwipeableDeleteCard(
                        paletteId: palette.id,
                        onDelete: {
                            viewModel.deletePalette(id: palette.id)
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
                        insertion: .opacity,
                        removal: .move(edge: .leading).combined(with: .opacity)
                    ))
                }
            }
            .padding(.vertical, 16)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.palettes.count)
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

// MARK: - Swipeable Delete Card (Rebuilt from Scratch)
/// Clean, reliable swipe-to-delete implementation with proper state management
struct SwipeableDeleteCard<Content: View>: View {
    let paletteId: UUID
    let onDelete: () -> Void
    let content: Content
    
    // Swipe state - use GestureState for automatic reset
    @GestureState private var isDragging: Bool = false
    @State private var dragOffset: CGFloat = 0
    @State private var cardState: CardState = .idle
    @State private var hasStartedDrag: Bool = false
    
    // Constants
    private let cardHeight: CGFloat = 220
    private let cornerRadius: CGFloat = 16
    // Threshold for fast, deliberate swipe
    private let deleteThreshold: CGFloat = 180
    // Minimum drag distance to consider it a swipe, not a tap
    private let minimumDragDistance: CGFloat = 25
    
    // Dynamic right corner radius - smoothly interpolates from rounded to square
    // Formula: rightCornerRadius = cornerRadius × (1 - swipeProgress)
    // At 0% swipe: fully rounded (16pt)
    // At 100% swipe (deleteThreshold): fully square (0pt)
    private var rightCornerRadius: CGFloat {
        let swipeProgress = min(1.0, abs(dragOffset) / deleteThreshold)
        return cornerRadius * (1.0 - swipeProgress)
    }
    
    private enum CardState: Equatable {
        case idle
        case dragging
        case deleting
    }
    
    init(paletteId: UUID, onDelete: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.paletteId = paletteId
        self.onDelete = onDelete
        self.content = content()
    }
    
    var body: some View {
        ZStack(alignment: .trailing) {
            // Delete background - only visible when swiping
            deleteBackground
            
            // Card content with drag gesture
            cardContent
        }
        .frame(height: cardHeight)
        .clipped()
        // Reset state when this view appears (important after sibling deletion)
        .onAppear {
            resetState()
        }
        // Also reset when palette ID changes (card recycling)
        .id(paletteId)
    }
    
    /// Completely reset the gesture state
    private func resetState() {
        dragOffset = 0
        cardState = .idle
        hasStartedDrag = false
    }
    
    // MARK: - Delete Background
    
    private var deleteBackground: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                
                // Red delete area - solid color, no fade effects
                ZStack {
                    Rectangle()
                        .fill(Color.red)
                    
                    // Trash icon - always fully visible, no scale/fade effects
                    VStack(spacing: 4) {
                        Image(systemName: "trash.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundColor(.white)
                        
                        Text("Delete")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.white)
                    }
                }
                .frame(width: visibleDeleteWidth(in: geometry))
            }
            .frame(height: cardHeight)
        }
        // Square left corners to seamlessly connect with card's square right edge
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: cornerRadius,
                topTrailingRadius: cornerRadius
            )
        )
        .opacity(dragOffset < 0 ? 1 : 0)
    }
    
    // MARK: - Card Content
    
    private var cardContent: some View {
        content
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: cornerRadius,
                    bottomLeadingRadius: cornerRadius,
                    bottomTrailingRadius: rightCornerRadius,
                    topTrailingRadius: rightCornerRadius
                )
            )
            .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            .offset(x: dragOffset)
            .contentShape(Rectangle()) // Ensure entire card area is tappable
            .gesture(swipeGesture)
            .simultaneousGesture(
                TapGesture()
                    .onEnded {
                        // Tap always returns card to idle state if not deleting
                        if cardState != .deleting && cardState != .idle {
                            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                resetState()
                            }
                        }
                    }
            )
    }
    
    // MARK: - Swipe Gesture
    
    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local) // Increased from 10 to 20
            .updating($isDragging) { _, state, _ in
                state = true
            }
            .onChanged { value in
                guard cardState != .deleting else { return }
                
                let translation = value.translation.width
                
                // Mark that we've started a drag gesture
                if abs(translation) > 5 {
                    hasStartedDrag = true
                }
                
                // Only allow left swipe (negative translation)
                if translation < 0 {
                    // Apply light resistance for visual feedback
                    let resistedTranslation = applyResistance(translation)
                    dragOffset = resistedTranslation
                } else if dragOffset < 0 {
                    // Allow recovery toward zero
                    dragOffset = min(0, dragOffset + translation)
                }
                
                cardState = .dragging
            }
            .onEnded { value in
                guard cardState != .deleting else { return }
                
                let velocity = value.predictedEndTranslation.width
                // Use the actual drag distance, not the resisted offset
                let actualDragDistance = abs(value.translation.width)
                
                // CRITICAL: Only trigger deletion with deliberate swipe
                // Must have dragged at least minimumDragDistance AND pass threshold
                let passedThreshold = actualDragDistance > deleteThreshold
                let hasHighVelocity = velocity < -800 && actualDragDistance > minimumDragDistance
                
                if hasStartedDrag && (passedThreshold || hasHighVelocity) {
                    // Trigger deletion - user made a clear, deliberate swipe
                    performDeletion()
                } else {
                    // ALWAYS snap back to idle - no partial state allowed
                    // Card returns completely to original position
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                        resetState()
                    }
                }
                
                // Reset drag tracking after gesture ends
                hasStartedDrag = false
            }
    }
    
    // MARK: - Helper Methods
    
    private func applyResistance(_ translation: CGFloat) -> CGFloat {
        // Light rubber-band effect for visual feedback
        // Use 0.85 to keep visual close to actual drag for better threshold detection
        let resistance: CGFloat = 0.85
        return translation * resistance
    }
    
    private func visibleDeleteWidth(in geometry: GeometryProxy) -> CGFloat {
        let width = -dragOffset
        return max(0, min(width, geometry.size.width))
    }
    
    private func performDeletion() {
        // Prevent multiple deletion triggers
        guard cardState != .deleting else { return }
        
        cardState = .deleting
        hasStartedDrag = false
        
        // Smooth deletion animation - card slides completely off screen
        // Only position changes, no opacity or scale effects
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            dragOffset = -UIScreen.main.bounds.width - 50 // Extra offset to ensure full exit
        }
        
        // Wait for card to fully exit screen, then remove and animate remaining cards up
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            HapticManager.success()
            
            // Execute deletion - remaining cards will smoothly slide up
            // Animation handled by LazyVStack's .animation modifier
            self.onDelete()
        }
    }
}

#Preview {
    MainScreenView()
        .environmentObject(AppViewModel())
        .environmentObject(PermissionManager.shared)
}
