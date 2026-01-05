//
//  FollowingListItem.swift
//  StreetBeats
//
//  List item for following/followers lists
//

import SwiftUI

struct FollowingListItem: View {
    let name: String
    let subtitle: String
    let imageBase64: String?
    let isLive: Bool
    let showFollowButton: Bool
    let isFollowing: Bool
    let onTap: () -> Void
    let onFollowTap: (() -> Void)?
    
    // Backwards-compatible initializer with imageURL parameter
    init(
        name: String,
        subtitle: String,
        imageURL: String?,
        isLive: Bool,
        showFollowButton: Bool,
        isFollowing: Bool,
        onTap: @escaping () -> Void,
        onFollowTap: (() -> Void)?
    ) {
        self.name = name
        self.subtitle = subtitle
        self.imageBase64 = nil  // imageURL is ignored, use imageBase64 instead
        self.isLive = isLive
        self.showFollowButton = showFollowButton
        self.isFollowing = isFollowing
        self.onTap = onTap
        self.onFollowTap = onFollowTap
    }
    
    // Primary initializer with Base64 support
    init(
        name: String,
        subtitle: String,
        imageBase64: String?,
        isLive: Bool,
        showFollowButton: Bool,
        isFollowing: Bool,
        onTap: @escaping () -> Void,
        onFollowTap: (() -> Void)?
    ) {
        self.name = name
        self.subtitle = subtitle
        self.imageBase64 = imageBase64
        self.isLive = isLive
        self.showFollowButton = showFollowButton
        self.isFollowing = isFollowing
        self.onTap = onTap
        self.onFollowTap = onFollowTap
    }
    
    var body: some View {
        HStack(spacing: Spacing.md) {
            // Avatar with live indicator
            ZStack(alignment: .bottomTrailing) {
                AvatarView(imageBase64: imageBase64, name: name, size: 48)
                
                if isLive {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 12, height: 12)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )
                        .offset(x: 2, y: 2)
                }
            }
            
            // Name and subtitle
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Text(subtitle)
                    .font(Typography.Caption.large)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            // Follow button or chevron
            if showFollowButton, let onFollowTap = onFollowTap {
                Button(action: onFollowTap) {
                    Image(systemName: isFollowing ? "checkmark.circle.fill" : "plus.circle")
                        .font(.title2)
                        .foregroundColor(isFollowing ? AppColors.success : AppColors.primary)
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
