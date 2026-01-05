//
//  OnboardingFlow.swift
//  StreetBeats
//
//  Simple onboarding flow for musician profile setup
//

import SwiftUI

struct OnboardingFlow: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @Environment(\.dismiss) private var dismiss
    
    let onComplete: (() -> Void)?
    
    init(onComplete: (() -> Void)? = nil) {
        self.onComplete = onComplete
    }
    
    var body: some View {
        MusicianSetupView(
            onComplete: {
                // Handle completion
                viewModel.completeOnboarding()
                
                // Call the completion handler if provided
                onComplete?()
                
                // Or dismiss if presented modally
                dismiss()
            }
        )
    }
}

// MARK: - Preview
struct OnboardingFlow_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingFlow()
    }
}
