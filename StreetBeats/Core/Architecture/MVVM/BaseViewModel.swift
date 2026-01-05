//
//  BaseViewModel.swift
//  StreetBeats
//
//  MVVM Architecture - Base ViewModel
//

import SwiftUI
import Combine

@MainActor
open class BaseViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var error: Error?
    @Published var successMessage: String?
    
    private var cancellables = Set<AnyCancellable>()
    
    public init() {}
    
    func handleError(_ error: Error) {
        self.error = error
        self.isLoading = false
    }
    
    func clearError() {
        self.error = nil
    }
    
    func showSuccess(_ message: String) {
        self.successMessage = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.successMessage = nil
        }
    }
}

// MARK: - ViewModelProtocol
@MainActor
protocol ViewModelProtocol: ObservableObject {
    func onAppear()
    func onDisappear()
}
