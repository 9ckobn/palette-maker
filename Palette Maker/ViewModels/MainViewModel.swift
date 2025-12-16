import Combine
import SwiftUI

/// ViewModel for the main/home screen
@MainActor
final class MainViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var showDeleteConfirmation: Bool = false
    @Published var paletteToDelete: Palette?
    
    private let persistenceManager: PersistenceManager
    private let permissionManager: PermissionManager
    private var cancellables = Set<AnyCancellable>()
    
    // Published palettes that properly trigger view updates
    @Published private(set) var palettes: [Palette] = []
    
    var hasPalettes: Bool {
        !palettes.isEmpty
    }
    
    var hasCameraPermission: Bool {
        permissionManager.hasCameraPermission
    }
    
    var hasPhotoLibraryPermission: Bool {
        permissionManager.hasPhotoLibraryPermission
    }
    
    init(
        persistenceManager: PersistenceManager = .shared,
        permissionManager: PermissionManager = .shared
    ) {
        self.persistenceManager = persistenceManager
        self.permissionManager = permissionManager
        
        // Sync palettes from persistence manager and observe changes
        self.palettes = persistenceManager.palettes
        
        persistenceManager.$palettes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newPalettes in
                self?.palettes = newPalettes
            }
            .store(in: &cancellables)
    }
    
    /// Refreshes the palettes list
    func refreshPalettes() {
        persistenceManager.loadPalettes()
    }
    
    /// Deletes a palette at specified offsets
    func deletePalettes(at offsets: IndexSet) {
        persistenceManager.deletePalettes(at: offsets)
    }
    
    /// Deletes a specific palette by ID
    func deletePalette(id: UUID) {
        persistenceManager.deletePalette(id: id)
    }
    
    /// Copies a hex color to clipboard
    func copyColor(_ hex: String) -> Bool {
        UIPasteboard.general.string = hex
        HapticManager.success()
        return true
    }
    
    /// Checks and refreshes permissions
    func checkPermissions() {
        permissionManager.checkCurrentPermissions()
    }
}
