//
//  LivePerformanceViewModel.swift
//  StreetBeats
//
//  ViewModel for Active Performance Screen - Uses Firebase for real data
//

import Foundation
import Combine
import CoreLocation
import FirebaseFirestore

@MainActor
public class LivePerformanceViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published public var duration: TimeInterval = 0
    @Published public var totalTips: Double = 0
    @Published public var listenersNearby: Int = 0
    @Published public var isEnding = false
    @Published public var isLive = true
    
    // Performance Details
    @Published public var performanceId: String
    @Published public var location: CLLocation
    @Published public var address: String?
    @Published public var performanceNote: String?
    @Published public var performanceTitle: String = ""
    
    // Error Handling
    @Published public var errorMessage: String?
    @Published public var showError = false
    @Published public var showEndConfirmation = false
    
    // MARK: - Private Properties
    private var timer: Timer?
    private var startTime: Date
    private var cancellables = Set<AnyCancellable>()
    private let firestoreService = ServiceContainer.shared.firestoreService
    private var tipsListener: ListenerRegistration?
    private var performanceListener: ListenerRegistration?
    private var isActive = true
    
    // MARK: - Computed Properties
    public var formattedDuration: String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    public var formattedTips: String {
        return String(format: "$%.2f", totalTips)
    }
    
    // MARK: - Initialization
    public init(
        performanceId: String,
        location: CLLocation = CLLocation(latitude: 42.3601, longitude: -71.0589),
        address: String? = "Boston Common",
        performanceNote: String? = nil,
        startTime: Date = Date()
    ) {
        self.performanceId = performanceId
        self.location = location
        self.address = address
        self.performanceNote = performanceNote
        self.startTime = startTime
        
        print("[LivePerformanceViewModel] Initialized with performanceId: \(performanceId)")
        
        startTimer()
        setupPerformanceListener()
        setupTipsListener()
    }
    
    // MARK: - Public Methods
    
    /// Show end performance confirmation
    public func requestEndPerformance() {
        showEndConfirmation = true
    }
    
    /// End the performance
    public func endPerformance() async -> Bool {
        isEnding = true
        isActive = false
        
        do {
            // Update Firebase - sets isLive to false
            try await firestoreService.endPerformance(id: performanceId)
            
            print("[LivePerformanceViewModel] Ending performance: \(performanceId)")
            print("[LivePerformanceViewModel] Duration: \(formattedDuration)")
            print("[LivePerformanceViewModel] Total tips: \(formattedTips)")
            print("[LivePerformanceViewModel] Total listeners: \(listenersNearby)")
            
            isLive = false
            stopTimer()
            cleanup()
            isEnding = false
            return true
            
        } catch {
            print("[LivePerformanceViewModel] Error ending performance: \(error)")
            errorMessage = "Failed to end performance. Please try again."
            showError = true
            isEnding = false
            isActive = true
            return false
        }
    }
    
    // MARK: - Private Methods
    
    private func startTimer() {
        // Calculate initial duration if resuming
        duration = Date().timeIntervalSince(startTime)
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self, self.isActive else { return }
            Task { @MainActor in
                self.duration = Date().timeIntervalSince(self.startTime)
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    /// Listen to performance document for real-time updates
    private func setupPerformanceListener() {
        let db = Firestore.firestore()
        
        performanceListener = db.collection("performances").document(performanceId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("[LivePerformanceViewModel] Performance listener error: \(error)")
                    return
                }
                
                guard let data = snapshot?.data() else {
                    print("[LivePerformanceViewModel] No performance data found")
                    return
                }
                
                Task { @MainActor in
                    // Update live status
                    self.isLive = data["isLive"] as? Bool ?? false
                    
                    // Update viewer count
                    self.listenersNearby = data["viewerCount"] as? Int ?? 0
                    
                    // Update total tips from performance
                    self.totalTips = data["totalTips"] as? Double ?? 0
                    
                    // Update title
                    if let title = data["title"] as? String {
                        self.performanceTitle = title
                    }
                    
                    // Update address
                    if let addr = data["address"] as? String {
                        self.address = addr
                    }
                    
                    // If start time is in Firebase, use it
                    if let timestamp = data["startTime"] as? Timestamp {
                        let fbStartTime = timestamp.dateValue()
                        if self.startTime != fbStartTime {
                            self.startTime = fbStartTime
                            self.duration = Date().timeIntervalSince(fbStartTime)
                        }
                    }
                    
                    print("[LivePerformanceViewModel] Updated from Firebase - isLive: \(self.isLive), tips: $\(self.totalTips), listeners: \(self.listenersNearby)")
                }
            }
    }
    
    /// Listen to tips for this specific performance
    private func setupTipsListener() {
        let db = Firestore.firestore()
        
        tipsListener = db.collection("tips")
            .whereField("performanceId", isEqualTo: performanceId)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self else { return }
                
                if let error = error {
                    print("[LivePerformanceViewModel] Tips listener error: \(error)")
                    return
                }
                
                guard let documents = snapshot?.documents else { return }
                
                let tipTotal = documents.compactMap { doc -> Double? in
                    doc.data()["amount"] as? Double
                }.reduce(0, +)
                
                Task { @MainActor in
                    self.totalTips = tipTotal
                    print("[LivePerformanceViewModel] Tips updated: $\(tipTotal) from \(documents.count) tips")
                }
            }
    }
    
    private func cleanup() {
        tipsListener?.remove()
        tipsListener = nil
        performanceListener?.remove()
        performanceListener = nil
    }
    
    deinit {
        isActive = false
        timer?.invalidate()
        timer = nil
        // Note: Can't call cleanup() here as it requires async context
        print("[LivePerformanceViewModel] Deinitialized")
    }
}
