//
//  ImageHelper.swift
//  StreetBeats
//
//  Utility for handling image compression and Base64 encoding
//  Used for storing profile images in Firestore
//

import UIKit

/// Helper class for image compression and Base64 encoding
/// Firestore has a 1MB document limit, so images must be compressed
public class ImageHelper {
    
    // MARK: - Configuration
    
    /// Maximum recommended image size for Firestore (in KB)
    /// Base64 encoding adds ~33% overhead, so 500KB image ≈ 667KB in Firestore
    public static let defaultMaxSizeKB = 500
    
    /// Maximum image dimension (width or height)
    public static let maxDimension: CGFloat = 512
    
    // MARK: - Encoding
    
    /// Compress and encode an image to Base64 string
    /// - Parameters:
    ///   - image: The UIImage to compress and encode
    ///   - maxSizeKB: Maximum size in kilobytes (default: 500KB)
    /// - Returns: Base64 encoded string, or nil if compression fails
    public static func compressAndEncode(image: UIImage, maxSizeKB: Int = defaultMaxSizeKB) -> String? {
        // First resize if too large
        let resizedImage = resizeImage(image, maxDimension: maxDimension)
        
        // Try to compress to target size
        guard let compressedData = compressImage(resizedImage, maxSizeKB: maxSizeKB) else {
            return nil
        }
        
        return compressedData.base64EncodedString()
    }
    
    /// Decode a Base64 string to UIImage
    /// - Parameter base64String: The Base64 encoded image string
    /// - Returns: UIImage, or nil if decoding fails
    public static func decode(base64String: String) -> UIImage? {
        guard let imageData = Data(base64Encoded: base64String) else {
            return nil
        }
        return UIImage(data: imageData)
    }
    
    // MARK: - Compression
    
    /// Compress image to target size
    /// - Parameters:
    ///   - image: The UIImage to compress
    ///   - maxSizeKB: Maximum size in kilobytes
    /// - Returns: Compressed image data, or nil if cannot reach target size
    public static func compressImage(_ image: UIImage, maxSizeKB: Int) -> Data? {
        let maxBytes = maxSizeKB * 1024
        
        // Start with high quality and reduce until we hit target size
        var compression: CGFloat = 0.9
        let minCompression: CGFloat = 0.1
        let step: CGFloat = 0.1
        
        var imageData = image.jpegData(compressionQuality: compression)
        
        while let data = imageData, data.count > maxBytes, compression > minCompression {
            compression -= step
            imageData = image.jpegData(compressionQuality: compression)
        }
        
        // If still too large, try PNG (sometimes smaller for simple images)
        if let data = imageData, data.count > maxBytes {
            if let pngData = image.pngData(), pngData.count < data.count {
                imageData = pngData
            }
        }
        
        // Final check - if still too large, resize further
        if let data = imageData, data.count > maxBytes {
            let scaleFactor = sqrt(Double(maxBytes) / Double(data.count))
            let newSize = CGSize(
                width: image.size.width * scaleFactor,
                height: image.size.height * scaleFactor
            )
            let smallerImage = resizeImage(image, to: newSize)
            imageData = smallerImage.jpegData(compressionQuality: 0.7)
        }
        
        return imageData
    }
    
    // MARK: - Resizing
    
    /// Resize image to fit within max dimension while maintaining aspect ratio
    /// - Parameters:
    ///   - image: The UIImage to resize
    ///   - maxDimension: Maximum width or height
    /// - Returns: Resized UIImage
    public static func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        
        // Check if resize is needed
        guard size.width > maxDimension || size.height > maxDimension else {
            return image
        }
        
        var newSize: CGSize
        if size.width > size.height {
            let ratio = maxDimension / size.width
            newSize = CGSize(width: maxDimension, height: size.height * ratio)
        } else {
            let ratio = maxDimension / size.height
            newSize = CGSize(width: size.width * ratio, height: maxDimension)
        }
        
        return resizeImage(image, to: newSize)
    }
    
    /// Resize image to specific size
    /// - Parameters:
    ///   - image: The UIImage to resize
    ///   - size: Target size
    /// - Returns: Resized UIImage
    public static func resizeImage(_ image: UIImage, to size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
    
    // MARK: - Validation
    
    /// Check if a Base64 string represents a valid image
    /// - Parameter base64String: The Base64 string to validate
    /// - Returns: True if valid image, false otherwise
    public static func isValidImage(base64String: String) -> Bool {
        return decode(base64String: base64String) != nil
    }
    
    /// Get the size of a Base64 encoded image in bytes
    /// - Parameter base64String: The Base64 string
    /// - Returns: Size in bytes
    public static func sizeInBytes(base64String: String) -> Int {
        // Base64 string length * 3/4 gives approximate byte size
        return (base64String.count * 3) / 4
    }
    
    /// Get the size of a Base64 encoded image in KB
    /// - Parameter base64String: The Base64 string
    /// - Returns: Size in kilobytes
    public static func sizeInKB(base64String: String) -> Double {
        return Double(sizeInBytes(base64String: base64String)) / 1024.0
    }
}
