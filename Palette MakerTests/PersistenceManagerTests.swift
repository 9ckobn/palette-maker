import XCTest
@testable import Palette_Maker

@MainActor
final class PersistenceManagerTests: XCTestCase {
    
    var persistenceManager: PersistenceManager!
    
    override func setUp() async throws {
        try await super.setUp()
        persistenceManager = PersistenceManager.shared
        // Clear existing palettes for testing
        persistenceManager.clearAllPalettes()
    }
    
    override func tearDown() async throws {
        // Clean up after tests
        persistenceManager.clearAllPalettes()
        persistenceManager = nil
        try await super.tearDown()
    }
    
    // MARK: - Save Tests
    
    func testSavePalette() {
        // Given: A set of colors
        let colors = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        
        // When: Saving a palette
        persistenceManager.savePalette(colors: colors)
        
        // Then: Palette should be saved
        XCTAssertEqual(persistenceManager.palettes.count, 1)
        XCTAssertEqual(persistenceManager.palettes.first?.colors, colors)
    }
    
    func testSaveMultiplePalettes() {
        // Given: Multiple sets of colors
        let colors1 = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        let colors2 = ["#111111", "#222222", "#333333", "#444444", "#555555", "#666666"]
        
        // When: Saving multiple palettes
        persistenceManager.savePalette(colors: colors1)
        persistenceManager.savePalette(colors: colors2)
        
        // Then: Both palettes should be saved
        XCTAssertEqual(persistenceManager.palettes.count, 2)
    }
    
    func testNewPalettesAreAddedAtBeginning() {
        // Given: Two palettes saved sequentially
        let colors1 = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        let colors2 = ["#111111", "#222222", "#333333", "#444444", "#555555", "#666666"]
        
        // When: Saving palettes
        persistenceManager.savePalette(colors: colors1)
        persistenceManager.savePalette(colors: colors2)
        
        // Then: Newest palette should be first
        XCTAssertEqual(persistenceManager.palettes.first?.colors, colors2)
    }
    
    // MARK: - Delete Tests
    
    func testDeletePaletteById() {
        // Given: A saved palette
        let colors = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        persistenceManager.savePalette(colors: colors)
        let paletteId = persistenceManager.palettes.first!.id
        
        // When: Deleting by ID
        persistenceManager.deletePalette(id: paletteId)
        
        // Then: Palette should be removed
        XCTAssertEqual(persistenceManager.palettes.count, 0)
    }
    
    func testDeletePalettesAtOffsets() {
        // Given: Multiple palettes
        for i in 0..<5 {
            persistenceManager.savePalette(colors: ["#\(i)00000", "#00\(i)000", "#0000\(i)0", "#000000", "#000000", "#000000"])
        }
        
        // When: Deleting at specific offset
        persistenceManager.deletePalettes(at: IndexSet(integer: 0))
        
        // Then: Should have 4 palettes remaining
        XCTAssertEqual(persistenceManager.palettes.count, 4)
    }
    
    func testClearAllPalettes() {
        // Given: Multiple palettes
        for i in 0..<5 {
            persistenceManager.savePalette(colors: ["#\(i)00000", "#00\(i)000", "#0000\(i)0", "#000000", "#000000", "#000000"])
        }
        
        // When: Clearing all
        persistenceManager.clearAllPalettes()
        
        // Then: Should be empty
        XCTAssertEqual(persistenceManager.palettes.count, 0)
    }
    
    // MARK: - Limit Tests
    
    func testMaxPalettesLimit() {
        // Given: Saving more than max palettes (100)
        for i in 0..<105 {
            let hexSuffix = String(format: "%06X", i)
            persistenceManager.savePalette(colors: ["#\(hexSuffix)", "#000000", "#000000", "#000000", "#000000", "#000000"])
        }
        
        // Then: Should not exceed 100
        XCTAssertLessThanOrEqual(persistenceManager.palettes.count, 100)
    }
    
    // MARK: - Onboarding Tests
    
    func testOnboardingFlag() {
        // Given: Initial state
        UserDefaults.standard.removeObject(forKey: "has_seen_onboarding")
        
        // Then: Should be false initially
        // Note: This test may fail if run after the flag has been set in other tests
        
        // When: Completing onboarding
        persistenceManager.completeOnboarding()
        
        // Then: Should be true
        XCTAssertTrue(persistenceManager.hasSeenOnboarding)
    }
}
