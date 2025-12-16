import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit

/// Service for extracting dominant colors from images using Core Image
final class ColorExtractionService {
    static let shared = ColorExtractionService()
    
    private let context: CIContext
    private let colorCount = 6
    
    private init() {
        context = CIContext(options: [.useSoftwareRenderer: false])
    }
    
    /// Extracts 6 dominant colors from an image
    /// - Parameter image: Source UIImage
    /// - Returns: Array of 6 hex color strings
    func extractColors(from image: UIImage) async -> [String] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self = self else {
                    continuation.resume(returning: self?.defaultColors() ?? [])
                    return
                }
                
                let colors = self.performColorExtraction(from: image)
                continuation.resume(returning: colors)
            }
        }
    }
    
    private func performColorExtraction(from image: UIImage) -> [String] {
        guard let cgImage = image.cgImage else {
            return defaultColors()
        }
        
        // Resize image for faster processing
        let resizedImage = resizeImage(cgImage, maxDimension: 150)
        
        // Get pixel data
        guard let pixelData = getPixelData(from: resizedImage) else {
            return defaultColors()
        }
        
        // Perform k-means clustering
        let dominantColors = kMeansClustering(pixelData: pixelData, k: colorCount)
        
        // Convert to hex strings
        let hexColors = dominantColors.map { rgbToHex($0) }
        
        return hexColors
    }
    
    private func resizeImage(_ cgImage: CGImage, maxDimension: CGFloat) -> CGImage {
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)
        
        let scale = min(maxDimension / width, maxDimension / height, 1.0)
        let newWidth = Int(width * scale)
        let newHeight = Int(height * scale)
        
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        
        guard let context = CGContext(
            data: nil,
            width: newWidth,
            height: newHeight,
            bitsPerComponent: 8,
            bytesPerRow: newWidth * 4,
            space: colorSpace,
            bitmapInfo: bitmapInfo.rawValue
        ) else {
            return cgImage
        }
        
        context.interpolationQuality = .medium
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: newWidth, height: newHeight))
        
        return context.makeImage() ?? cgImage
    }
    
    private func getPixelData(from cgImage: CGImage) -> [(r: Int, g: Int, b: Int)]? {
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = width * bytesPerPixel
        
        var pixelData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
        
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: bitmapInfo.rawValue
        ) else {
            return nil
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        var colors: [(r: Int, g: Int, b: Int)] = []
        
        // Sample every nth pixel for performance
        let sampleRate = max(1, (width * height) / 5000)
        
        for i in stride(from: 0, to: pixelData.count, by: bytesPerPixel * sampleRate) {
            let r = Int(pixelData[i])
            let g = Int(pixelData[i + 1])
            let b = Int(pixelData[i + 2])
            let a = Int(pixelData[i + 3])
            
            // Skip transparent pixels
            if a > 128 {
                colors.append((r: r, g: g, b: b))
            }
        }
        
        return colors.isEmpty ? nil : colors
    }
    
    /// K-means clustering algorithm for color quantization
    private func kMeansClustering(pixelData: [(r: Int, g: Int, b: Int)], k: Int) -> [(r: Int, g: Int, b: Int)] {
        guard !pixelData.isEmpty else { return defaultRGBColors() }
        
        // Initialize centroids using k-means++ for better initial placement
        var centroids = initializeCentroids(from: pixelData, k: k)
        
        let maxIterations = 20
        
        for _ in 0..<maxIterations {
            // Assign pixels to nearest centroid
            var clusters: [[( r: Int, g: Int, b: Int)]] = Array(repeating: [], count: k)
            
            for pixel in pixelData {
                var minDistance = Int.max
                var closestIndex = 0
                
                for (index, centroid) in centroids.enumerated() {
                    let distance = colorDistance(pixel, centroid)
                    if distance < minDistance {
                        minDistance = distance
                        closestIndex = index
                    }
                }
                
                clusters[closestIndex].append(pixel)
            }
            
            // Update centroids
            var newCentroids: [(r: Int, g: Int, b: Int)] = []
            for cluster in clusters {
                if cluster.isEmpty {
                    // Keep old centroid if cluster is empty
                    newCentroids.append(centroids[newCentroids.count])
                } else {
                    let avgR = cluster.reduce(0) { $0 + $1.r } / cluster.count
                    let avgG = cluster.reduce(0) { $0 + $1.g } / cluster.count
                    let avgB = cluster.reduce(0) { $0 + $1.b } / cluster.count
                    newCentroids.append((r: avgR, g: avgG, b: avgB))
                }
            }
            
            // Check for convergence
            let converged = zip(centroids, newCentroids).allSatisfy { old, new in
                colorDistance(old, new) < 5
            }
            
            centroids = newCentroids
            
            if converged { break }
        }
        
        // Sort by luminance for better visual ordering
        return centroids.sorted { luminance($0) > luminance($1) }
    }
    
    /// K-means++ initialization for better centroid placement
    private func initializeCentroids(from pixelData: [(r: Int, g: Int, b: Int)], k: Int) -> [(r: Int, g: Int, b: Int)] {
        guard !pixelData.isEmpty else { return defaultRGBColors() }
        
        var centroids: [(r: Int, g: Int, b: Int)] = []
        
        // First centroid: random pixel
        centroids.append(pixelData.randomElement()!)
        
        // Subsequent centroids: weighted by distance to nearest existing centroid
        while centroids.count < k {
            var distances: [Double] = []
            
            for pixel in pixelData {
                let minDist = centroids.map { Double(colorDistance(pixel, $0)) }.min() ?? 0
                distances.append(minDist * minDist) // Square for weighting
            }
            
            let totalDistance = distances.reduce(0, +)
            guard totalDistance > 0 else {
                // Fallback: add random pixel
                centroids.append(pixelData.randomElement()!)
                continue
            }
            
            // Weighted random selection
            let threshold = Double.random(in: 0..<totalDistance)
            var cumulative = 0.0
            
            for (index, distance) in distances.enumerated() {
                cumulative += distance
                if cumulative >= threshold {
                    centroids.append(pixelData[index])
                    break
                }
            }
            
            // Fallback if we didn't add a centroid
            if centroids.count < k && distances.count == pixelData.count {
                centroids.append(pixelData.randomElement()!)
            }
        }
        
        return Array(centroids.prefix(k))
    }
    
    private func colorDistance(_ c1: (r: Int, g: Int, b: Int), _ c2: (r: Int, g: Int, b: Int)) -> Int {
        // Weighted Euclidean distance (human eye is more sensitive to green)
        let rDiff = c1.r - c2.r
        let gDiff = c1.g - c2.g
        let bDiff = c1.b - c2.b
        return (2 * rDiff * rDiff) + (4 * gDiff * gDiff) + (3 * bDiff * bDiff)
    }
    
    private func luminance(_ color: (r: Int, g: Int, b: Int)) -> Double {
        // Relative luminance formula
        return 0.299 * Double(color.r) + 0.587 * Double(color.g) + 0.114 * Double(color.b)
    }
    
    private func rgbToHex(_ color: (r: Int, g: Int, b: Int)) -> String {
        return String(format: "#%02X%02X%02X", color.r, color.g, color.b)
    }
    
    private func defaultColors() -> [String] {
        // Fallback colors if extraction fails
        return ["#2C3E50", "#E74C3C", "#3498DB", "#2ECC71", "#F39C12", "#9B59B6"]
    }
    
    private func defaultRGBColors() -> [(r: Int, g: Int, b: Int)] {
        return [
            (r: 44, g: 62, b: 80),
            (r: 231, g: 76, b: 60),
            (r: 52, g: 152, b: 219),
            (r: 46, g: 204, b: 113),
            (r: 243, g: 156, b: 18),
            (r: 155, g: 89, b: 182)
        ]
    }
}
