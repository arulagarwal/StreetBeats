//
//  SplashView.swift
//  StreetBeats
//
//  Splash screen with app logo and branding
//

import SwiftUI

struct SplashView: View {
    @State private var isAnimating = false
    let onComplete: () -> Void
    
    var body: some View {
        ZStack {
            // Blue gradient background
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.primary,
                    AppColors.primaryDark
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: Spacing.xl) {
                // Logo circle
                ZStack {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 120, height: 120)
                        .scaleEffect(isAnimating ? 1.0 : 0.8)
                        .opacity(isAnimating ? 1.0 : 0.0)
                    
                    Image(systemName: "music.note")
                        .font(.system(size: 50))
                        .foregroundColor(AppColors.primary)
                        .scaleEffect(isAnimating ? 1.0 : 0.5)
                }
                
                // App name
                Text("StreetBeat")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .opacity(isAnimating ? 1.0 : 0.0)
                
                // Tagline
                Text("Discover Live Music")
                    .font(Typography.Body.large)
                    .foregroundColor(.white.opacity(0.9))
                    .opacity(isAnimating ? 1.0 : 0.0)
            }
            .onAppear {
                withAnimation(.easeOut(duration: 1.0)) {
                    isAnimating = true
                }
                
                // Navigate after delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    onComplete()
                }
            }
        }
    }
}

#Preview {
    SplashView(onComplete: {})
}
