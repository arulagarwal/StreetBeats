//
//  AuthenticationFlowView.swift
//  StreetBeats
//
//  Authentication flow navigation
//

import SwiftUI
import Combine

struct AuthenticationFlowView: View {
    @EnvironmentObject var coordinator: NavigationCoordinator
    @EnvironmentObject var appState: AppState
    @State private var isCheckingAuth = true
    @State private var cancellables = Set<AnyCancellable>()
    
    var body: some View {
        ZStack {
            if isCheckingAuth {
                // Splash Screen
                SplashContentView()
                    .transition(.opacity)
            } else {
                // Login Flow
                NavigationStack(path: $coordinator.navigationPath) {
                    LoginView()
                        .navigationDestination(for: NavigationRoute.self) { route in
                            switch route {
                            case .signUp:
                                SignUpView()
                            case .forgotPassword:
                                ForgotPasswordView()
                            case .roleSelection:
                                RoleSelectionView()
                            default:
                                EmptyView()
                            }
                        }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isCheckingAuth)
        .onAppear {
            checkAuthState()
        }
    }
    
    private func checkAuthState() {
        // Set a timeout - if auth check takes too long, show login
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            if isCheckingAuth {
                withAnimation {
                    isCheckingAuth = false
                }
            }
        }
        
        // Small delay to show splash, then check if already authenticated
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            // If user is already authenticated, coordinator will switch flow
            // Otherwise, show the login screen
            if !coordinator.isAuthenticated {
                withAnimation {
                    isCheckingAuth = false
                }
            }
        }
    }
}

// MARK: - Splash Content View
struct SplashContentView: View {
    @State private var isAnimating = false
    @State private var showTagline = false
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.primary,
                    AppColors.primary.opacity(0.8)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 24) {
                Spacer()
                
                // App Icon / Logo
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 120, height: 120)
                        .scaleEffect(isAnimating ? 1.1 : 1.0)
                    
                    Image(systemName: "music.note.list")
                        .font(.system(size: 50, weight: .medium))
                        .foregroundColor(.white)
                        .scaleEffect(isAnimating ? 1.05 : 1.0)
                }
                .animation(
                    Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true),
                    value: isAnimating
                )
                
                // App Name
                VStack(spacing: 8) {
                    Text("StreetBeats")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                    
                    // Tagline
                    if showTagline {
                        Text("Discover Live Street Music")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white.opacity(0.8))
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                
                Spacer()
                
                // Loading indicator
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(1.2)
                    
                    Text("Loading...")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.7))
                }
                .padding(.bottom, 60)
            }
        }
        .onAppear {
            withAnimation {
                isAnimating = true
            }
            
            // Show tagline with a slight delay
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(.easeOut(duration: 0.5)) {
                    showTagline = true
                }
            }
        }
    }
}

// MARK: - Preview
struct AuthenticationFlowView_Previews: PreviewProvider {
    static var previews: some View {
        AuthenticationFlowView()
            .environmentObject(NavigationCoordinator.shared)
            .environmentObject(AppState.shared)
    }
}
