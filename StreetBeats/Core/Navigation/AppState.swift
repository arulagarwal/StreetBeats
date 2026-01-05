//
//  AppState.swift
//  StreetBeats
//
//  Global app state management
//

import SwiftUI
import Combine

// MARK: - App State
@MainActor
class AppState: ObservableObject {
    static let shared = AppState()
    
    // MARK: - Published Properties
    @Published var currentUser: User?
    @Published var isLoading: Bool = false
    @Published var error: AppError?
    @Published var successMessage: String?
    
    // Performance Data
    @Published var activePerformances: [Performance] = []
    @Published var nearbyPerformances: [Performance] = []
    @Published var currentPerformance: Performance?
    
    // User Data
    @Published var followingList: [User] = []
    @Published var transactionHistory: [Transaction] = []
    @Published var totalEarnings: Double = 0.0
    
    // Location Data
    @Published var userLocation: LocationCoordinate?
    @Published var selectedLocation: LocationCoordinate?
    
    // UI State
    @Published var showLocationPermissionAlert: Bool = false
    @Published var showPaymentSheet: Bool = false
    @Published var refreshTrigger: UUID = UUID()
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    private init() {}
    
    // MARK: - State Management Methods
    func setLoading(_ loading: Bool) {
        isLoading = loading
    }
    
    func showError(_ error: AppError) {
        self.error = error
        
        // Auto-dismiss after 5 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            if self.error?.id == error.id {
                self.error = nil
            }
        }
    }
    
    func showSuccess(_ message: String) {
        successMessage = message
        
        // Auto-dismiss after 3 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            self.successMessage = nil
        }
    }
    
    func clearMessages() {
        error = nil
        successMessage = nil
    }
    
    func refresh() {
        refreshTrigger = UUID()
    }
}

// MARK: - App Error
struct AppError: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let type: ErrorType
    
    enum ErrorType {
        case network
        case authentication
        case payment
        case location
        case validation
        case general
    }
    
    static func == (lhs: AppError, rhs: AppError) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Location Coordinate
struct LocationCoordinate: Equatable {
    let latitude: Double
    let longitude: Double
    let address: String?
    
    static let defaultBoston = LocationCoordinate(
        latitude: 42.3601,
        longitude: -71.0589,
        address: "Boston, MA"
    )
}
