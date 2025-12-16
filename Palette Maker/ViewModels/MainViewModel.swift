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
    
    var palettes: [Palette] {
        persistenceManager.palettes
    }
    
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
    }
    
    /// Refreshes the palettes list
    func refreshPalettes() {
        persistenceManager.loadPalettes()
    }
    
    /// Deletes a palette at specified offsets
    func deletePalettes(at offsets: IndexSet) {
        HapticManager.mediumImpact()
        persistenceManager.deletePalettes(at: offsets)
    }
    
    /// Deletes a specific palette
    func deletePalette(_ palette: Palette) {
        HapticManager.mediumImpact()
        persistenceManager.deletePalette(id: palette.id)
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
