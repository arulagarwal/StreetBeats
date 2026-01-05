//
//  ActivePerformanceView.swift
//  StreetBeats
//
//  Screen showing live performance with real-time stats from Firebase
//

import SwiftUI
import CoreLocation

struct ActivePerformanceView: View {
    @StateObject private var viewModel: LivePerformanceViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var coordinator: NavigationCoordinator
    
    init(
        performanceId: String,
        location: CLLocation = CLLocation(latitude: 42.3601, longitude: -71.0589),
        address: String? = "Boston Common",
        performanceNote: String? = nil,
        startTime: Date = Date()
    ) {
        _viewModel = StateObject(wrappedValue: LivePerformanceViewModel(
            performanceId: performanceId,
            location: location,
            address: address,
            performanceNote: performanceNote,
            startTime: startTime
        ))
    }
    
    var body: some View {
        ZStack {
            // Gradient Background
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.primary,
                    AppColors.primaryDark
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top spacer - smaller to leave room for button
                Spacer()
                    .frame(minHeight: 20, maxHeight: 60)
                
                // Center Content - fixed height container
                VStack(spacing: Spacing.md) {
                    // Pulsing Animation
                    PulsingCircles()
                    
                    // Live Badge
                    LiveBadge(isLive: viewModel.isLive)
                    
                    // Performance Title
                    if !viewModel.performanceTitle.isEmpty {
                        Text(viewModel.performanceTitle)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.white)
                    }
                }
                
                Spacer()
                    .frame(height: Spacing.lg)
                
                // Stats Section
                StatsSection(
                    duration: viewModel.formattedDuration,
                    tips: viewModel.formattedTips,
                    listeners: viewModel.listenersNearby
                )
                
                Spacer()
                    .frame(height: Spacing.lg)
                
                // End Performance Button - fixed position above tab bar
                EndPerformanceButton(
                    isLoading: viewModel.isEnding,
                    onTap: viewModel.requestEndPerformance
                )
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, 90) // Fixed padding for tab bar clearance
            }
        }
        .navigationBarHidden(true)
        .statusBarStyle(.lightContent)
        .confirmationDialog(
            "End Performance",
            isPresented: $viewModel.showEndConfirmation,
            titleVisibility: .visible
        ) {
            Button("End Performance", role: .destructive) {
                Task {
                    let success = await viewModel.endPerformance()
                    if success {
                        // Navigate back to home
                        coordinator.switchTab(to: 0)
                        dismiss()
                    }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure you want to end your performance? This will stop broadcasting your location.")
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An error occurred")
        }
        .onChange(of: viewModel.isLive) { _, isLive in
            // If performance ends externally (from Firebase), navigate back
            if !isLive && !viewModel.isEnding {
                coordinator.switchTab(to: 0)
                dismiss()
            }
        }
    }
}

// MARK: - Pulsing Circles Animation
private struct PulsingCircles: View {
    @State private var animate1 = false
    @State private var animate2 = false
    @State private var animate3 = false
    
    // Fixed size to prevent layout shifts during animation
    private let containerSize: CGFloat = 260
    
    var body: some View {
        ZStack {
            // Pulsing circles - rendered independently to prevent layout shifts
            pulsingRings
                .drawingGroup() // Renders animation in separate layer, prevents layout impact
            
            // Static center elements
            Circle()
                .fill(Color.white.opacity(0.3))
                .frame(width: 80, height: 80)
            
            Image(systemName: "waveform")
                .font(.system(size: 32, weight: .medium))
                .foregroundColor(.white)
        }
        .frame(width: containerSize, height: containerSize)
        .fixedSize()
        .onAppear {
            withAnimation(Animation.easeOut(duration: 2.0).repeatForever(autoreverses: false)) {
                animate1 = true
            }
            withAnimation(Animation.easeOut(duration: 2.0).repeatForever(autoreverses: false).delay(0.4)) {
                animate2 = true
            }
            withAnimation(Animation.easeOut(duration: 2.0).repeatForever(autoreverses: false).delay(0.8)) {
                animate3 = true
            }
        }
    }
    
    private var pulsingRings: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.2), lineWidth: 2)
                .frame(width: 200, height: 200)
                .scaleEffect(animate3 ? 1.3 : 1.0)
                .opacity(animate3 ? 0 : 0.5)
            
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 2)
                .frame(width: 160, height: 160)
                .scaleEffect(animate2 ? 1.3 : 1.0)
                .opacity(animate2 ? 0 : 0.7)
            
            Circle()
                .stroke(Color.white.opacity(0.4), lineWidth: 2)
                .frame(width: 120, height: 120)
                .scaleEffect(animate1 ? 1.3 : 1.0)
                .opacity(animate1 ? 0 : 1.0)
        }
    }
}

// MARK: - Live Badge
private struct LiveBadge: View {
    let isLive: Bool
    @State private var isPulsing = false
    
    var body: some View {
        HStack(spacing: Spacing.xs) {
            // Wrap in fixed frame to prevent layout shift during animation
            ZStack {
                Circle()
                    .fill(isLive ? Color.white : Color.gray)
                    .frame(width: 8, height: 8)
                    .scaleEffect(isPulsing && isLive ? 1.2 : 1.0)
                    .opacity(isPulsing && isLive ? 0.5 : 1.0)
            }
            .frame(width: 10, height: 10) // Fixed frame slightly larger than max scale
            
            Text(isLive ? "YOU'RE LIVE" : "ENDING...")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .tracking(1.2)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(Color.white.opacity(0.2))
        .cornerRadius(20)
        .onAppear {
            withAnimation(Animation.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}

// MARK: - Stats Section
private struct StatsSection: View {
    let duration: String
    let tips: String
    let listeners: Int
    
    var body: some View {
        VStack(spacing: Spacing.md) {
            HStack(spacing: Spacing.xl) {
                PerformanceStatItem(
                    icon: "clock.fill",
                    label: "Duration",
                    value: duration
                )
                
                PerformanceStatItem(
                    icon: "dollarsign.circle.fill",
                    label: "Tips",
                    value: tips
                )
            }
            .padding(.horizontal, Spacing.lg)
            
            HStack {
                Image(systemName: "person.2.fill")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
                
                Text("Listeners Nearby")
                    .font(Typography.Body.small)
                    .foregroundColor(.white.opacity(0.8))
                
                Spacer()
                
                Text("\(listeners)")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit() // Prevents layout shift when count changes
                    .foregroundColor(.white)
                    .frame(minWidth: 50, alignment: .trailing) // Fixed minimum width
            }
            .padding(Spacing.md)
            .background(Color.white.opacity(0.15))
            .cornerRadius(12)
            .padding(.horizontal, Spacing.lg)
        }
    }
}

// MARK: - Performance Stat Item
private struct PerformanceStatItem: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: Spacing.xs) {
            HStack(spacing: Spacing.xxs) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
                
                Text(label)
                    .font(Typography.Caption.large)
                    .foregroundColor(.white.opacity(0.8))
            }
            
            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .monospacedDigit() // Prevents layout shift when digits change
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.md)
        .background(Color.white.opacity(0.15))
        .cornerRadius(12)
    }
}

// MARK: - End Performance Button
private struct EndPerformanceButton: View {
    let isLoading: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: AppColors.primary))
                        .scaleEffect(0.9)
                } else {
                    Text("End Performance")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(AppColors.primary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(Color.white)
            .cornerRadius(28)
            .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
        }
        .disabled(isLoading)
    }
}

// MARK: - Status Bar Style
extension View {
    func statusBarStyle(_ style: UIStatusBarStyle) -> some View {
        modifier(StatusBarStyleModifier(style: style))
    }
}

struct StatusBarStyleModifier: ViewModifier {
    let style: UIStatusBarStyle
    
    func body(content: Content) -> some View {
        content
            .onAppear {
                UIApplication.shared.setStatusBarStyle(style, animated: true)
            }
    }
}

extension UIApplication {
    func setStatusBarStyle(_ style: UIStatusBarStyle, animated: Bool) {
        if let windowScene = connectedScenes.first as? UIWindowScene {
            windowScene.windows.first?.rootViewController?.setNeedsStatusBarAppearanceUpdate()
        }
    }
}

#Preview {
    NavigationView {
        ActivePerformanceView(performanceId: "preview-123")
            .environmentObject(NavigationCoordinator.shared)
    }
}
