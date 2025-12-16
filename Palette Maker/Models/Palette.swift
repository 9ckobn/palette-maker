import Foundation
import SwiftUI

// MARK: - Palette Model
/// Represents a color palette extracted from an image
struct Palette: Identifiable, Codable, Equatable {
    let id: UUID
    let colors: [String] // Array of 6 hex color strings
    let createdAt: Date
    let thumbnailData: Data? // Optional compressed thumbnail
    
    init(id: UUID = UUID(), colors: [String], createdAt: Date = Date(), thumbnailData: Data? = nil) {
        self.id = id
        self.colors = colors
        self.createdAt = createdAt
        self.thumbnailData = thumbnailData
    }
    
    /// Converts hex string to SwiftUI Color
    static func color(from hex: String) -> Color {
        let cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&int)
        
        let r, g, b: UInt64
        switch cleanHex.count {
        case 3: // RGB (12-bit)
            (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (128, 128, 128) // Default gray
        }
        
        return Color(
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255
        )
    }
}

// MARK: - App Theme Colors
enum AppColors {
    static let primaryRed = Color(hex: "870207")
    static let primaryOrange = Color(hex: "D98600")
    
    static var gradient: LinearGradient {
        LinearGradient(
            colors: [primaryRed, primaryOrange],
            startPoint: .leading,
            endPoint: .trailing
        )
    }
    
    static var verticalGradient: LinearGradient {
        LinearGradient(
            colors: [primaryRed, primaryOrange],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Color Extension for Hex
extension Color {
    init(hex: String) {
        let cleanHex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleanHex).scanHexInt64(&int)
        
        let r, g, b: UInt64
        switch cleanHex.count {
        case 3:
            (r, g, b) = ((int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (r, g, b) = (int >> 16, int >> 8 & 0xFF, int & 0xFF)
        default:
            (r, g, b) = (128, 128, 128)
        }
        
        self.init(
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255
        )
    }
    
    /// Converts Color to hex string
    func toHex() -> String {
        guard let components = UIColor(self).cgColor.components else { return "000000" }
        
        let r: CGFloat = components.count > 0 ? components[0] : 0
        let g: CGFloat = components.count > 1 ? components[1] : 0
        let b: CGFloat = components.count > 2 ? components[2] : 0
        
        return String(
            format: "#%02X%02X%02X",
            Int(r * 255),
            Int(g * 255),
            Int(b * 255)
        )
    }
}

// MARK: - Image Source Type
enum ImageSourceType {
    case camera
    case photoLibrary
}

// MARK: - Permission Status
enum AppPermissionStatus {
    case notDetermined
    case authorized
    case denied
    case restricted
    
    var isGranted: Bool {
        self == .authorized
    }
}

// MARK: - App Navigation State
enum AppScreen: Equatable {
    case splash
    case onboarding
    case permissionRequest
    case main
    case camera
    case photoPicker
    case result(image: UIImage)
    case settings
    
    static func == (lhs: AppScreen, rhs: AppScreen) -> Bool {
        switch (lhs, rhs) {
        case (.splash, .splash),
             (.onboarding, .onboarding),
             (.permissionRequest, .permissionRequest),
             (.main, .main),
             (.camera, .camera),
             (.photoPicker, .photoPicker),
             (.settings, .settings):
            return true
        case (.result, .result):
            return true
        default:
            return false
        }
    }
}
