//
//  AvatarView.swift
//  StreetBeats
//
//  Design System - Avatar View Component
//  Supports both Base64 images and URL images (future)
//

import SwiftUI

public struct AvatarView: View {
    let imageBase64: String?
    let imageURL: String?  // Kept for backwards compatibility, but not used
    let name: String?
    let size: CGFloat
    
    // Primary initializer with Base64 support
    public init(imageBase64: String? = nil, name: String? = nil, size: CGFloat = 40) {
        self.imageBase64 = imageBase64
        self.imageURL = nil
        self.name = name
        self.size = size
    }
    
    // Backwards-compatible initializer (imageURL parameter is ignored)
    public init(imageURL: String?, name: String? = nil, size: CGFloat = 40) {
        self.imageBase64 = nil
        self.imageURL = imageURL
        self.name = name
        self.size = size
    }
    
    // Full initializer
    public init(imageBase64: String?, imageURL: String?, name: String?, size: CGFloat) {
        self.imageBase64 = imageBase64
        self.imageURL = imageURL
        self.name = name
        self.size = size
    }
    
    public var body: some View {
        if let base64 = imageBase64, let image = decodeBase64Image(base64) {
            // Show Base64 decoded image
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else if let name = name, !name.isEmpty {
            // Show initials when no image
            Circle()
                .fill(AppColors.primary.opacity(0.1))
                .frame(width: size, height: size)
                .overlay(
                    Text(getInitials(from: name))
                        .font(.system(size: size * 0.35, weight: .medium))
                        .foregroundColor(AppColors.primary)
                )
        } else {
            // Default person icon
            Circle()
                .fill(AppColors.neutral200)
                .frame(width: size, height: size)
                .overlay(
                    Image(systemName: "person.fill")
                        .foregroundColor(AppColors.neutral500)
                        .font(.system(size: size * 0.4))
                )
        }
    }
    
    private func getInitials(from name: String) -> String {
        let components = name.split(separator: " ")
        let initials = components.compactMap { $0.first }.prefix(2)
        return String(initials).uppercased()
    }
    
    private func decodeBase64Image(_ base64String: String) -> UIImage? {
        guard let imageData = Data(base64Encoded: base64String) else {
            return nil
        }
        return UIImage(data: imageData)
    }
}

#Preview {
    VStack(spacing: Spacing.lg) {
        AvatarView(name: "John Doe", size: 32)
        AvatarView(name: "Jane Smith", size: 48)
        AvatarView(size: 60)
        AvatarView(imageBase64: nil, name: "Test User", size: 80)
    }
    .padding()
}
