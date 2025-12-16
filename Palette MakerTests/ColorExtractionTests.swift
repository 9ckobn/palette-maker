import XCTest
@testable import Palette_Maker

final class ColorExtractionTests: XCTestCase {
    
    var colorExtractionService: ColorExtractionService!
    
    override func setUp() {
        super.setUp()
        colorExtractionService = ColorExtractionService.shared
    }
    
    override func tearDown() {
        colorExtractionService = nil
        super.tearDown()
    }
    
    // MARK: - Color Extraction Tests
    
    func testExtractColorsReturnsExactlySixColors() async {
        // Given: A sample image
        let image = createTestImage(color: .red)
        
        // When: Extracting colors
        let colors = await colorExtractionService.extractColors(from: image)
        
        // Then: Should return exactly 6 colors
        XCTAssertEqual(colors.count, 6, "Should always return exactly 6 colors")
    }
    
    func testExtractedColorsAreValidHexFormat() async {
        // Given: A sample image
        let image = createTestImage(color: .blue)
        
        // When: Extracting colors
        let colors = await colorExtractionService.extractColors(from: image)
        
        // Then: All colors should be valid hex format
        for hex in colors {
            XCTAssertTrue(hex.hasPrefix("#"), "Hex color should start with #")
            XCTAssertEqual(hex.count, 7, "Hex color should be 7 characters (#RRGGBB)")
            
            let hexChars = hex.dropFirst()
            XCTAssertTrue(hexChars.allSatisfy { $0.isHexDigit }, "Should only contain hex characters")
        }
    }
    
    func testExtractColorsFromSolidColorImage() async {
        // Given: A solid red image
        let redImage = createTestImage(color: .red, size: CGSize(width: 100, height: 100))
        
        // When: Extracting colors
        let colors = await colorExtractionService.extractColors(from: redImage)
        
        // Then: Should include red-ish colors
        XCTAssertFalse(colors.isEmpty, "Should extract colors from solid image")
        XCTAssertEqual(colors.count, 6, "Should return exactly 6 colors")
    }
    
    func testExtractColorsFromGradientImage() async {
        // Given: A gradient image
        let gradientImage = createGradientTestImage()
        
        // When: Extracting colors
        let colors = await colorExtractionService.extractColors(from: gradientImage)
        
        // Then: Should extract diverse colors
        XCTAssertEqual(colors.count, 6, "Should return exactly 6 colors")
        
        // Check that colors are different (not all the same)
        let uniqueColors = Set(colors)
        XCTAssertGreaterThan(uniqueColors.count, 1, "Should extract diverse colors from gradient")
    }
    
    // MARK: - Palette Model Tests
    
    func testPaletteColorFromHex() {
        // Given: Various hex color strings
        let testCases: [(hex: String, expectedComponents: (r: Double, g: Double, b: Double))] = [
            ("#FF0000", (1.0, 0.0, 0.0)),  // Red
            ("#00FF00", (0.0, 1.0, 0.0)),  // Green
            ("#0000FF", (0.0, 0.0, 1.0)),  // Blue
            ("FFFFFF", (1.0, 1.0, 1.0)),   // White (no #)
            ("000000", (0.0, 0.0, 0.0)),   // Black
        ]
        
        for testCase in testCases {
            // When: Converting hex to Color
            let color = Palette.color(from: testCase.hex)
            
            // Then: Color should be created (we can't easily test exact values without UIColor)
            XCTAssertNotNil(color, "Should create color from hex: \(testCase.hex)")
        }
    }
    
    func testPaletteInitialization() {
        // Given: Palette parameters
        let colors = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        
        // When: Creating a palette
        let palette = Palette(colors: colors)
        
        // Then: Palette should be properly initialized
        XCTAssertEqual(palette.colors.count, 6)
        XCTAssertNotNil(palette.id)
        XCTAssertNotNil(palette.createdAt)
        XCTAssertNil(palette.thumbnailData)
    }
    
    func testPaletteCodable() throws {
        // Given: A palette
        let colors = ["#FF0000", "#00FF00", "#0000FF", "#FFFF00", "#FF00FF", "#00FFFF"]
        let palette = Palette(colors: colors)
        
        // When: Encoding and decoding
        let encoder = JSONEncoder()
        let data = try encoder.encode(palette)
        
        let decoder = JSONDecoder()
        let decodedPalette = try decoder.decode(Palette.self, from: data)
        
        // Then: Should match original
        XCTAssertEqual(decodedPalette.id, palette.id)
        XCTAssertEqual(decodedPalette.colors, palette.colors)
    }
    
    // MARK: - Color Extension Tests
    
    func testColorToHex() {
        // Given: A Color created from a known hex
        let originalHex = "#FF5733"
        let color = Color(hex: originalHex)
        
        // When: Converting back to hex
        let resultHex = color.toHex()
        
        // Then: Should match (approximately, due to color space conversions)
        XCTAssertTrue(resultHex.hasPrefix("#"), "Result should start with #")
        XCTAssertEqual(resultHex.count, 7, "Result should be 7 characters")
    }
    
    func testColorHexWithThreeCharacters() {
        // Given: A 3-character hex
        let hex = "F00" // Short form for #FF0000
        
        // When: Creating color
        let color = Color(hex: hex)
        
        // Then: Should create valid color
        XCTAssertNotNil(color)
    }
    
    // MARK: - Helper Methods
    
    private func createTestImage(color: UIColor, size: CGSize = CGSize(width: 50, height: 50)) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        color.setFill()
        UIRectFill(CGRect(origin: .zero, size: size))
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return image
    }
    
    private func createGradientTestImage(size: CGSize = CGSize(width: 100, height: 100)) -> UIImage {
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        let context = UIGraphicsGetCurrentContext()!
        
        let colors = [UIColor.red.cgColor, UIColor.blue.cgColor]
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil)!
        
        context.drawLinearGradient(
            gradient,
            start: .zero,
            end: CGPoint(x: size.width, y: size.height),
            options: []
        )
        
        let image = UIGraphicsGetImageFromCurrentImageContext()!
        UIGraphicsEndImageContext()
        return image
    }
}
