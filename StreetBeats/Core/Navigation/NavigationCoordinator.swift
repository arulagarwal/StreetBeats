//
//  NavigationCoordinator.swift
//  StreetBeats
//
//  Main Navigation Controller for managing app-wide navigation state
//

import SwiftUI
import Combine

// MARK: - Navigation Coordinator
@MainActor
class NavigationCoordinator: ObservableObject {
    static let shared = NavigationCoordinator()
    
    // MARK: - Published Properties
    @Published var currentFlow: NavigationFlow = .authentication
    @Published var isAuthenticated: Bool = false
    @Published var currentUserRole: UserRole? = nil
    @Published var showOnboarding: Bool = false
    @Published var activeModal: ModalType? = nil
    @Published var navigationPath = NavigationPath()
    @Published var selectedTab: Int = 0
    
    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private let userDefaults = UserDefaults.standard
    
    // MARK: - Constants
    private enum Keys {
        static let hasCompletedOnboarding = "hasCompletedOnboarding"
        static let lastSelectedTab = "lastSelectedTab"
    }
    
    // MARK: - Initialization
    private init() {
        loadPersistedState()
        setupBindings()
    }
    
    // MARK: - Setup
    private func setupBindings() {
        // Observe authentication changes from ServiceContainer
        ServiceContainer.shared.authService.isAuthenticatedPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isAuthenticated in
                self?.handleAuthenticationChange(isAuthenticated)
            }
            .store(in: &cancellables)
        
        // Observe user role changes and sync with AppState
        ServiceContainer.shared.authService.currentUserPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                self?.currentUserRole = user?.role
                // Sync user to AppState for app-wide access
                AppState.shared.currentUser = user
            }
            .store(in: &cancellables)
    }
    
    // MARK: - State Management
    private func loadPersistedState() {
        showOnboarding = !userDefaults.bool(forKey: Keys.hasCompletedOnboarding)
        // Always start at Home tab (0) when app launches
        // This ensures listeners see Home view, not Map view
        selectedTab = 0
    }
    
    private func handleAuthenticationChange(_ isAuthenticated: Bool) {
        self.isAuthenticated = isAuthenticated
        
        if isAuthenticated {
            if showOnboarding {
                currentFlow = .onboarding
            } else {
                currentFlow = .main
            }
        } else {
            currentFlow = .authentication
            navigationPath = NavigationPath()
        }
    }
    
    // MARK: - Navigation Methods
    func navigate(to route: NavigationRoute) {
        switch route {
        // Authentication Flow
        case .login:
            currentFlow = .authentication
        case .signUp, .forgotPassword, .roleSelection:
            navigationPath.append(route)
            
        // Onboarding Flow
        case .musicianSetup, .listenerSetup, .onboardingComplete:
            navigationPath.append(route)
            
        // Main Flow Entry Points
        case .performerHome, .listenerHome:
            currentFlow = .main
            
        // Performer Routes
        case .goLive, .activePerformance, .performanceStats,
             .performerProfile, .earnings, .performanceHistory:
            navigationPath.append(route)
            
        // Listener Routes
        case .mapView, .artistProfile, .sendTip,
             .following, .listenerProfile, .transactionHistory:
            navigationPath.append(route)
            
        // Shared Routes
        case .settings, .editProfile, .notifications, .help, .about:
            navigationPath.append(route)
            
        // Deep Link Support
        case .deepLink(let url):
            handleDeepLink(url)
        }
    }
    
    private func handleDeepLink(_ url: URL) {
        print("[NavigationCoordinator] Handling deep link: \(url)")
    }
    
    func presentModal(_ modal: ModalType) {
        activeModal = modal
    }
    
    func dismissModal() {
        activeModal = nil
    }
    
    func popToRoot() {
        navigationPath = NavigationPath()
    }
    
    func completeOnboarding() {
        showOnboarding = false
        currentFlow = .main
        userDefaults.set(true, forKey: Keys.hasCompletedOnboarding)
    }
    
    func switchTab(to index: Int) {
        selectedTab = index
        userDefaults.set(index, forKey: Keys.lastSelectedTab)
    }
    
    func resetTabToHome() {
        selectedTab = 0
        userDefaults.set(0, forKey: Keys.lastSelectedTab)
    }
    
    func resetAppState() {
        isAuthenticated = false
        currentUserRole = nil
        showOnboarding = true
        navigationPath = NavigationPath()
        selectedTab = 0
        activeModal = nil
        
        userDefaults.removeObject(forKey: Keys.hasCompletedOnboarding)
        userDefaults.removeObject(forKey: Keys.lastSelectedTab)
    }
}

// MARK: - Navigation Flow
enum NavigationFlow {
    case authentication
    case onboarding
    case main
}

// MARK: - Modal Type
enum ModalType: Identifiable {
    case goLive
    case sendTip(performerId: String)
    case filter
    case performanceDetails(performanceId: String)
    case settings
    
    var id: String {
        switch self {
        case .goLive: return "goLive"
        case .sendTip(let id): return "sendTip_\(id)"
        case .filter: return "filter"
        case .performanceDetails(let id): return "performance_\(id)"
        case .settings: return "settings"
        }
    }
}
