//
//  FollowButton.swift
//  StreetBeats
//
//  Follow/Following button for artist profiles
//

import SwiftUI

struct FollowButton: View {
    @State var isFollowing: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: isFollowing ? "checkmark" : "plus")
                    .font(.caption)
                Text(isFollowing ? "Following" : "Follow")
                    .font(Typography.Body.medium)
                    .fontWeight(.medium)
            }
            .foregroundColor(isFollowing ? AppColors.textSecondary : AppColors.primary)
            .padding(.horizontal, Spacing.md)
            .padding(.vertical, Spacing.sm)
            .background(
                isFollowing ? AppColors.neutral100 : Color.white
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isFollowing ? AppColors.neutral300 : AppColors.primary, lineWidth: 1.5)
            )
            .cornerRadius(20)
        }
    }
}
