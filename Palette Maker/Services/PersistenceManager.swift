import Combine
import Foundation
import SwiftUI
import UIKit

/// Manages persistent storage for palettes using UserDefaults
@MainActor
final class PersistenceManager: ObservableObject {
    static let shared = PersistenceManager()
    
    private let palettesKey = "saved_palettes"
    private let hasSeenOnboardingKey = "has_seen_onboarding"
    private let maxPalettes = 100
    
    @Published private(set) var palettes: [Palette] = []
    
    private init() {
        loadPalettes()
    }
    
    // MARK: - Onboarding
    
    /// Returns true if user has completed onboarding
    var hasSeenOnboarding: Bool {
        get {
            UserDefaults.standard.bool(forKey: hasSeenOnboardingKey)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: hasSeenOnboardingKey)
        }
    }
    
    /// Marks onboarding as completed
    func completeOnboarding() {
        hasSeenOnboarding = true
    }
    
    // MARK: - Palette Management
    
    /// Loads palettes from UserDefaults
    func loadPalettes() {
        guard let data = UserDefaults.standard.data(forKey: palettesKey) else {
            palettes = []
            return
        }
        
        do {
            let decoder = JSONDecoder()
            palettes = try decoder.decode([Palette].self, from: data)
            // Sort by newest first
            palettes.sort { $0.createdAt > $1.createdAt }
        } catch {
            print("Error loading palettes: \(error)")
            palettes = []
        }
    }
    
    /// Saves a new palette
    /// - Parameters:
    ///   - colors: Array of 6 hex color strings
    ///   - thumbnail: Optional UIImage for thumbnail
    func savePalette(colors: [String], thumbnail: UIImage? = nil) {
        // Compress thumbnail if provided
        var thumbnailData: Data?
        if let thumbnail = thumbnail {
            thumbnailData = thumbnail.jpegData(compressionQuality: 0.3)
        }
        
        let palette = Palette(
            colors: colors,
            thumbnailData: thumbnailData
        )
        
        // Add new palette at the beginning
        palettes.insert(palette, at: 0)
        
        // Enforce maximum limit
        if palettes.count > maxPalettes {
            palettes = Array(palettes.prefix(maxPalettes))
        }
        
        persistPalettes()
    }
    
    /// Deletes a palette by ID
    func deletePalette(id: UUID) {
        palettes.removeAll { $0.id == id }
        persistPalettes()
    }
    
    /// Deletes palettes at specified offsets
    func deletePalettes(at offsets: IndexSet) {
        palettes.remove(atOffsets: offsets)
        persistPalettes()
    }
    
    /// Clears all palettes
    func clearAllPalettes() {
        palettes = []
        persistPalettes()
    }
    
    private func persistPalettes() {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(palettes)
            UserDefaults.standard.set(data, forKey: palettesKey)
            // Force immediate save to disk
            UserDefaults.standard.synchronize()
        } catch {
            print("Error saving palettes: \(error)")
        }
    }
}
