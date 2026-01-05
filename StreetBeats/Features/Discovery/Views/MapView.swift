//
//  MapView.swift
//  StreetBeats
//
//  Map view for discovering nearby live performances
//  Integrates location services for user location and performer discovery
//

import SwiftUI
import MapKit
import CoreLocation
import FirebaseFirestore

struct MapView: View {
    // ViewModel injected from parent (ListenerTabView) for shared state
    @ObservedObject var viewModel: DiscoveryViewModel
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var selectedPerformance: Performance?
    @State private var showPerformanceDetail = false
    @State private var showLocationPermission = false
    @State private var showBackgroundLocationPrompt = false
    @State private var isUserTrackingEnabled = true
    @State private var showSearchDropdown = false
    @FocusState private var isSearchFocused: Bool
    
    // Default region (Boston)
    private let defaultRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 42.3601, longitude: -71.0589),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    
    var body: some View {
        ZStack(alignment: .top) {
            mapContent
            overlayContent
        }
        .sheet(isPresented: $showLocationPermission) {
            LocationPermissionView(
                onPermissionGranted: {
                    viewModel.startLocationUpdates()
                },
                onPermissionDenied: nil,
                requestAlwaysAuthorization: false
            )
        }
        .sheet(isPresented: $showBackgroundLocationPrompt) {
            BackgroundLocationPromptView(
                onAllow: {
                    viewModel.startBackgroundLocationUpdates()
                },
                onSkip: { }
            )
        }
        .sheet(isPresented: $showPerformanceDetail) {
            if let performance = selectedPerformance {
                PerformanceDetailSheet(performance: performance, viewModel: viewModel)
            }
        }
        .task {
            // Only check location permission - data is loaded by parent (ListenerTabView)
            checkLocationPermission()
        }
        .onAppear {
            setupInitialMapRegion()
        }
        .onDisappear {
            if !viewModel.hasBackgroundLocationAccess {
                viewModel.stopLocationUpdates()
            }
        }
    }
    
    // MARK: - Map Content
    
    private var mapContent: some View {
        Map(position: $cameraPosition) {
            userAnnotationContent
            performerAnnotations
        }
        .mapStyle(.standard(elevation: .realistic))
        .mapControls {
            MapCompass()
            MapScaleView()
        }
        .ignoresSafeArea(edges: .bottom)
        .onChange(of: viewModel.mapRegionCenter) { _, newCenter in
            handleMapCenterChange(newCenter)
        }
    }
    
    @MapContentBuilder
    private var userAnnotationContent: some MapContent {
        if viewModel.isLocationEnabled {
            UserAnnotation()
        }
    }
    
    @MapContentBuilder
    private var performerAnnotations: some MapContent {
        ForEach(viewModel.filteredPerformances) { performance in
            Annotation(
                performance.performerName,
                coordinate: performance.location.coordinate,
                anchor: .bottom
            ) {
                mapPinView(for: performance)
            }
        }
    }
    
    private func mapPinView(for performance: Performance) -> some View {
        PerformerMapPin(
            performer: performance.performerName,
            isLive: performance.isLive,
            isSelected: selectedPerformance?.id == performance.id
        )
        .onTapGesture {
            withAnimation(.spring(response: 0.3)) {
                selectedPerformance = performance
            }
        }
    }
    
    private func handleMapCenterChange(_ newCenter: CLLocation?) {
        guard let center = newCenter else { return }
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(
                center: center.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            ))
        }
    }
    
    // MARK: - Overlay Content
    
    private var overlayContent: some View {
        VStack(spacing: 0) {
            searchBarOverlay
            
            Spacer()
            
            if viewModel.locationPermissionDenied {
                locationPermissionBanner
            }
            
            bottomControls
            
            if let performance = selectedPerformance {
                MapPerformanceCard(
                    performance: performance,
                    distance: viewModel.distanceToPerformance(performance),
                    onClose: {
                        withAnimation(.spring(response: 0.3)) {
                            selectedPerformance = nil
                        }
                    },
                    onDirections: {
                        openDirections(to: performance)
                    },
                    onViewProfile: {
                        showPerformanceDetail = true
                    }
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
    
    // MARK: - Search Bar Overlay
    
    private var searchBarOverlay: some View {
        VStack(spacing: 0) {
            // Search input field
            HStack(spacing: Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(AppColors.textTertiary)
                
                TextField("Search performers, genres...", text: $viewModel.searchQuery)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .focused($isSearchFocused)
                    .onChange(of: isSearchFocused) { _, focused in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showSearchDropdown = focused && !viewModel.searchQuery.isEmpty
                        }
                    }
                    .onChange(of: viewModel.searchQuery) { _, newValue in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showSearchDropdown = isSearchFocused && !newValue.isEmpty
                        }
                        // Auto-zoom when search results change
                        if !newValue.isEmpty {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                zoomToFitSearchResults()
                            }
                        }
                    }
                
                // Clear button when there's text
                if !viewModel.searchQuery.isEmpty {
                    Button(action: {
                        viewModel.clearSearch()
                        showSearchDropdown = false
                        // Reset zoom to user location or default
                        resetMapZoom()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(AppColors.textTertiary)
                    }
                }
            }
            .padding(Spacing.md)
            .background(AppColors.surface)
            .cornerRadius(12)
            .shadow(color: Shadows.medium.color, radius: Shadows.medium.radius, x: Shadows.medium.x, y: Shadows.medium.y)
            
            // Search results dropdown
            if showSearchDropdown && viewModel.isSearching {
                searchResultsDropdown
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.sm)
    }
    
    private var searchResultsDropdown: some View {
        VStack(spacing: 0) {
            if viewModel.filteredPerformances.isEmpty {
                // No results state
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(AppColors.textTertiary)
                    Text("No performers found")
                        .font(Typography.Body.medium)
                        .foregroundColor(AppColors.textSecondary)
                    Spacer()
                }
                .padding(Spacing.md)
            } else {
                // Results list (show max 5 results)
                let resultsToShow = Array(viewModel.filteredPerformances.prefix(5))
                
                VStack(spacing: 0) {
                    ForEach(resultsToShow) { performance in
                        SearchResultRow(performance: performance) {
                            selectSearchResult(performance)
                        }
                        
                        if performance.id != resultsToShow.last?.id {
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                }
                
                // Show "View all on map" if more results
                if viewModel.filteredPerformances.count > 5 {
                    Divider()
                    Button(action: {
                        isSearchFocused = false
                        showSearchDropdown = false
                        zoomToFitSearchResults()
                    }) {
                        HStack {
                            Image(systemName: "map")
                                .foregroundColor(AppColors.primary)
                            Text("View all \(viewModel.filteredPerformances.count) on map")
                                .font(Typography.Body.medium)
                                .foregroundColor(AppColors.primary)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        .padding(Spacing.md)
                    }
                }
            }
        }
        .background(AppColors.surface)
        .cornerRadius(12)
        .shadow(color: Shadows.medium.color, radius: Shadows.medium.radius, x: Shadows.medium.x, y: Shadows.medium.y)
        .padding(.top, Spacing.xs)
    }
    
    // MARK: - Search Result Selection
    
    private func selectSearchResult(_ performance: Performance) {
        // Hide dropdown and keyboard
        isSearchFocused = false
        showSearchDropdown = false
        
        // Select the performance and zoom to it
        withAnimation(.spring(response: 0.3)) {
            selectedPerformance = performance
            cameraPosition = .region(MKCoordinateRegion(
                center: performance.location.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))
        }
        isUserTrackingEnabled = false
    }
    
    // MARK: - Auto-Zoom Functions
    
    private func zoomToFitSearchResults() {
        let performances = viewModel.filteredPerformances
        
        guard !performances.isEmpty else { return }
        
        if performances.count == 1 {
            // Single result - zoom directly to it
            let performance = performances[0]
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(MKCoordinateRegion(
                    center: performance.location.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                ))
            }
        } else {
            // Multiple results - calculate bounding region
            let coordinates = performances.map { $0.location.coordinate }
            let region = regionToFit(coordinates: coordinates)
            
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(region)
            }
        }
        
        isUserTrackingEnabled = false
    }
    
    private func regionToFit(coordinates: [CLLocationCoordinate2D]) -> MKCoordinateRegion {
        guard !coordinates.isEmpty else { return defaultRegion }
        
        var minLat = coordinates[0].latitude
        var maxLat = coordinates[0].latitude
        var minLon = coordinates[0].longitude
        var maxLon = coordinates[0].longitude
        
        for coord in coordinates {
            minLat = min(minLat, coord.latitude)
            maxLat = max(maxLat, coord.latitude)
            minLon = min(minLon, coord.longitude)
            maxLon = max(maxLon, coord.longitude)
        }
        
        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2,
            longitude: (minLon + maxLon) / 2
        )
        
        // Add padding to the span
        let latDelta = max((maxLat - minLat) * 1.5, 0.02)
        let lonDelta = max((maxLon - minLon) * 1.5, 0.02)
        
        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latDelta, longitudeDelta: lonDelta)
        )
    }
    
    private func resetMapZoom() {
        if let userLocation = viewModel.userLocation {
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(MKCoordinateRegion(
                    center: userLocation.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                ))
            }
            isUserTrackingEnabled = true
        } else {
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(defaultRegion)
            }
        }
    }
    
    // MARK: - Location Permission Banner
    
    private var locationPermissionBanner: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "location.slash.fill")
                .foregroundColor(AppColors.warning)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Location Disabled")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text("Enable location to see nearby performers")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textSecondary)
            }
            
            Spacer()
            
            Button("Enable") {
                viewModel.openLocationSettings()
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(AppColors.primary)
        }
        .padding(Spacing.md)
        .background(AppColors.surface)
        .cornerRadius(12)
        .shadow(color: Shadows.small.color, radius: Shadows.small.radius, x: Shadows.small.x, y: Shadows.small.y)
        .padding(.horizontal, Spacing.md)
        .padding(.bottom, Spacing.sm)
    }
    
    // MARK: - Bottom Controls
    
    private var bottomControls: some View {
        HStack {
            Spacer()
            
            VStack(spacing: Spacing.sm) {
                Button(action: {
                    centerMapOnUserLocation()
                }) {
                    Image(systemName: isUserTrackingEnabled ? "location.fill" : "location")
                        .font(.system(size: 20))
                        .foregroundColor(isUserTrackingEnabled ? AppColors.primary : AppColors.textSecondary)
                        .frame(width: 44, height: 44)
                        .background(AppColors.surface)
                        .clipShape(Circle())
                        .shadow(color: Shadows.small.color, radius: Shadows.small.radius, x: Shadows.small.x, y: Shadows.small.y)
                }
            }
            .padding(.trailing, Spacing.md)
            .padding(.bottom, Spacing.md)
        }
    }
    
    // MARK: - Center on User Location
    
    private func centerMapOnUserLocation() {
        if let userLocation = viewModel.userLocation {
            withAnimation(.easeInOut(duration: 0.5)) {
                cameraPosition = .region(MKCoordinateRegion(
                    center: userLocation.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                ))
                isUserTrackingEnabled = true
            }
        } else {
            // Request location if not available
            Task {
                await viewModel.requestCurrentLocation()
                if let userLocation = viewModel.userLocation {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        cameraPosition = .region(MKCoordinateRegion(
                            center: userLocation.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        ))
                        isUserTrackingEnabled = true
                    }
                }
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func setupInitialMapRegion() {
        if let userLocation = viewModel.userLocation {
            cameraPosition = .region(MKCoordinateRegion(
                center: userLocation.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
            ))
        } else {
            cameraPosition = .region(defaultRegion)
        }
    }
    
    private func checkLocationPermission() {
        if viewModel.needsLocationPermission {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showLocationPermission = true
            }
        } else if viewModel.isLocationEnabled {
            viewModel.startLocationUpdates()
        }
    }
    
    private func openDirections(to performance: Performance) {
        let coordinate = performance.location.coordinate
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = "\(performance.performerName) - \(performance.title)"
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
        ])
    }
}

// MARK: - Map Performance Card

private struct MapPerformanceCard: View {
    let performance: Performance
    let distance: Double?
    let onClose: () -> Void
    let onDirections: () -> Void
    let onViewProfile: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            handleBar
            cardContent
            actionButtons
        }
        .background(AppColors.surface)
        .cornerRadius(20, corners: [.topLeft, .topRight])
        .shadow(color: Shadows.large.color, radius: Shadows.large.radius, x: Shadows.large.x, y: Shadows.large.y)
    }
    
    private var handleBar: some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(AppColors.textTertiary.opacity(0.3))
            .frame(width: 36, height: 4)
            .padding(.top, Spacing.sm)
    }
    
    private var cardContent: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            performerAvatar
            performerInfo
            Spacer()
            closeButton
        }
        .padding(Spacing.md)
    }
    
    private var performerAvatar: some View {
        AvatarView(
            imageBase64: performance.performerProfileImageBase64,
            name: performance.performerName,
            size: 56
        )
    }
    
    private var performerInfo: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            performerNameRow
            
            Text(performance.title)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textSecondary)
            
            statsRow
        }
    }
    
    private var performerNameRow: some View {
        HStack {
            Text(performance.performerName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            if performance.isLive {
                liveBadge
            }
        }
    }
    
    private var liveBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(Color.red)
                .frame(width: 6, height: 6)
            Text("LIVE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.red)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color.red.opacity(0.1))
        .cornerRadius(4)
    }
    
    private var statsRow: some View {
        HStack(spacing: Spacing.md) {
            if let dist = distance {
                Label(String(format: "%.1f km", dist), systemImage: "location")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
            
            Label("\(performance.viewerCount)", systemImage: "eye")
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.textTertiary)
            
            Label(String(format: "$%.0f", performance.totalTips), systemImage: "dollarsign.circle")
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.success)
        }
    }
    
    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(AppColors.textTertiary)
                .frame(width: 28, height: 28)
                .background(AppColors.background)
                .clipShape(Circle())
        }
    }
    
    private var actionButtons: some View {
        HStack(spacing: Spacing.md) {
            Button(action: onDirections) {
                HStack {
                    Image(systemName: "arrow.triangle.turn.up.right.diamond")
                    Text("Directions")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(AppColors.primary.opacity(0.1))
                .cornerRadius(22)
            }
            
            Button(action: onViewProfile) {
                HStack {
                    Image(systemName: "person.fill")
                    Text("View")
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(AppColors.primary)
                .cornerRadius(22)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.bottom, Spacing.md)
    }
}

// MARK: - Performance Detail Sheet

struct PerformanceDetailSheet: View {
    let performance: Performance
    let viewModel: DiscoveryViewModel
    @Environment(\.dismiss) private var dismiss
    
    // State for viewer tracking
    @State private var hasIncrementedViewer = false
    
    // State for real-time updates
    @State private var currentViewerCount: Int
    @State private var currentTotalTips: Double
    
    // State for follow functionality
    @State private var isFollowing = false
    @State private var isCheckingFollowStatus = true
    @State private var isTogglingFollow = false
    
    // State for tip sheet
    @State private var showTipSheet = false
    
    // Real-time listener reference
    @State private var performanceListener: ListenerRegistration?
    
    // Firebase service
    private let firestoreService = FirestoreService.shared
    
    init(performance: Performance, viewModel: DiscoveryViewModel) {
        self.performance = performance
        self.viewModel = viewModel
        self._currentViewerCount = State(initialValue: performance.viewerCount)
        self._currentTotalTips = State(initialValue: performance.totalTips)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    performerHeader
                    statsSection
                    locationSection
                    descriptionSection
                    Spacer(minLength: Spacing.xl)
                    actionButtons
                }
                .padding(Spacing.lg)
            }
            .background(AppColors.background)
            .navigationTitle("Performance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        handleDismiss()
                    }
                }
            }
        }
        .onAppear {
            handleAppear()
        }
        .onDisappear {
            // Clean up the real-time listener
            performanceListener?.remove()
            performanceListener = nil
            
            // Safety: decrement if view disappears without Done button
            if hasIncrementedViewer {
                decrementViewerCount()
            }
        }
        .sheet(isPresented: $showTipSheet) {
            TipPaymentView(
                performerId: performance.performerId,
                performerName: performance.performerName,
                performanceId: performance.id
            )
        }
    }
    
    // MARK: - Lifecycle Handlers
    
    private func handleAppear() {
        // Increment viewer count
        incrementViewerCount()
        
        // Check follow status
        checkFollowStatus()
        
        // Setup real-time listener for performance updates
        setupPerformanceListener()
    }
    
    private func handleDismiss() {
        // Clean up the real-time listener
        performanceListener?.remove()
        performanceListener = nil
        
        // Decrement viewer count before dismissing
        if hasIncrementedViewer {
            decrementViewerCount()
        }
        dismiss()
    }
    
    // MARK: - Viewer Count Management
    
    private func incrementViewerCount() {
        guard !hasIncrementedViewer else { return }
        
        // Mark as incremented BEFORE the async call to prevent double execution
        hasIncrementedViewer = true
        
        Task {
            do {
                try await firestoreService.incrementViewerCount(performanceId: performance.id)
                // Don't update currentViewerCount locally - let the real-time listener handle it
                print("[PerformanceDetailSheet] Incremented viewer count for performance: \(performance.id)")
            } catch {
                // Reset flag if increment failed
                hasIncrementedViewer = false
                print("[PerformanceDetailSheet] Failed to increment viewer count: \(error)")
            }
        }
    }
    
    private func decrementViewerCount() {
        guard hasIncrementedViewer else { return }
        
        // Mark as decremented BEFORE the async call to prevent double execution
        hasIncrementedViewer = false
        
        Task {
            do {
                try await firestoreService.decrementViewerCount(performanceId: performance.id)
                print("[PerformanceDetailSheet] Decremented viewer count for performance: \(performance.id)")
            } catch {
                print("[PerformanceDetailSheet] Failed to decrement viewer count: \(error)")
            }
        }
    }
    
    // MARK: - Follow Status
    
    private func checkFollowStatus() {
        guard let currentUser = ServiceContainer.shared.currentUser else {
            isCheckingFollowStatus = false
            return
        }
        
        Task {
            do {
                let following = try await firestoreService.isFollowing(
                    followerId: currentUser.id,
                    performerId: performance.performerId
                )
                await MainActor.run {
                    isFollowing = following
                    isCheckingFollowStatus = false
                }
            } catch {
                print("[PerformanceDetailSheet] Failed to check follow status: \(error)")
                await MainActor.run {
                    isCheckingFollowStatus = false
                }
            }
        }
    }
    
    private func toggleFollow() {
        guard let currentUser = ServiceContainer.shared.currentUser else { return }
        guard !isTogglingFollow else { return }
        
        isTogglingFollow = true
        
        Task {
            do {
                if isFollowing {
                    try await firestoreService.unfollowPerformer(
                        followerId: currentUser.id,
                        performerId: performance.performerId
                    )
                    await MainActor.run {
                        isFollowing = false
                    }
                } else {
                    try await firestoreService.followPerformer(
                        followerId: currentUser.id,
                        performerId: performance.performerId
                    )
                    await MainActor.run {
                        isFollowing = true
                    }
                }
            } catch {
                print("[PerformanceDetailSheet] Failed to toggle follow: \(error)")
            }
            
            await MainActor.run {
                isTogglingFollow = false
            }
        }
    }
    
    // MARK: - Real-time Listener
    
    private func setupPerformanceListener() {
        // Remove any existing listener
        performanceListener?.remove()
        
        // Set up real-time listener for performance document
        let db = Firestore.firestore()
        performanceListener = db.collection("performances").document(performance.id)
            .addSnapshotListener { [self] snapshot, error in
                if let error = error {
                    print("[PerformanceDetailSheet] Listener error: \(error)")
                    return
                }
                
                guard let data = snapshot?.data() else {
                    print("[PerformanceDetailSheet] No performance data found")
                    return
                }
                
                // Update viewer count from Firebase
                if let viewerCount = data["viewerCount"] as? Int {
                    currentViewerCount = viewerCount
                }
                
                // Update total tips from Firebase
                if let totalTips = data["totalTips"] as? Double {
                    currentTotalTips = totalTips
                }
                
                print("[PerformanceDetailSheet] Real-time update - viewers: \(currentViewerCount), tips: $\(currentTotalTips)")
            }
    }
    
    // MARK: - View Components
    
    private var performerHeader: some View {
        VStack(spacing: Spacing.md) {
            AvatarView(
                imageBase64: performance.performerProfileImageBase64,
                name: performance.performerName,
                size: 100
            )
            
            if performance.isLive {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                    Text("LIVE NOW")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.red)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.1))
                .cornerRadius(16)
            }
            
            Text(performance.performerName)
                .font(.system(size: 28, weight: .bold))
                .foregroundColor(AppColors.textPrimary)
            
            Text(performance.title)
                .font(Typography.Body.large)
                .foregroundColor(AppColors.textSecondary)
        }
    }
    
    private var statsSection: some View {
        HStack(spacing: Spacing.xl) {
            PerformanceStatItem(value: "\(currentViewerCount)", label: "Viewers", icon: "eye")
            PerformanceStatItem(value: String(format: "$%.0f", currentTotalTips), label: "Tips", icon: "dollarsign.circle")
            PerformanceStatItem(value: performance.genre?.rawValue ?? "Other", label: "Genre", icon: "music.note")
        }
        .padding(.vertical, Spacing.md)
    }
    
    private var locationSection: some View {
        Label(performance.address ?? "Unknown location", systemImage: "mappin.and.ellipse")
            .font(Typography.Body.medium)
            .foregroundColor(AppColors.textSecondary)
    }
    
    @ViewBuilder
    private var descriptionSection: some View {
        if let description = performance.description, !description.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("About this performance")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(AppColors.textPrimary)
                
                Text(description)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Spacing.md)
        }
    }
    
    private var actionButtons: some View {
        VStack(spacing: Spacing.md) {
            Button(action: { showTipSheet = true }) {
                HStack {
                    Image(systemName: "dollarsign.circle.fill")
                    Text("Send Tip")
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(AppColors.success)
                .cornerRadius(28)
            }
            
            Button(action: { toggleFollow() }) {
                HStack {
                    if isCheckingFollowStatus || isTogglingFollow {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: isFollowing ? .white : AppColors.primary))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: isFollowing ? "checkmark" : "person.badge.plus")
                        Text(isFollowing ? "Following" : "Follow")
                    }
                }
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(isFollowing ? .white : AppColors.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(isFollowing ? AppColors.primary : AppColors.primary.opacity(0.1))
                .cornerRadius(28)
            }
            .disabled(isCheckingFollowStatus || isTogglingFollow)
        }
    }
}

// MARK: - Search Result Row

private struct SearchResultRow: View {
    let performance: Performance
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: Spacing.md) {
                // Performer avatar with profile image support
                AvatarView(
                    imageBase64: performance.performerProfileImageBase64,
                    name: performance.performerName,
                    size: 44
                )
                
                // Performance info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Spacing.xs) {
                        Text(performance.performerName)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppColors.textPrimary)
                        
                        if performance.isLive {
                            HStack(spacing: 2) {
                                Circle()
                                    .fill(Color.red)
                                    .frame(width: 6, height: 6)
                                Text("LIVE")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.red)
                            }
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.1))
                            .cornerRadius(4)
                        }
                    }
                    
                    Text(performance.title)
                        .font(Typography.Caption.large)
                        .foregroundColor(AppColors.textSecondary)
                        .lineLimit(1)
                    
                    HStack(spacing: Spacing.sm) {
                        if let genre = performance.genre {
                            Label(genre.rawValue, systemImage: "music.note")
                                .font(Typography.Caption.small)
                                .foregroundColor(AppColors.textTertiary)
                        }
                        
                        if let address = performance.address {
                            Label(address, systemImage: "mappin")
                                .font(Typography.Caption.small)
                                .foregroundColor(AppColors.textTertiary)
                                .lineLimit(1)
                        }
                    }
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(Spacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Performance Stat Item

private struct PerformanceStatItem: View {
    let value: String
    let label: String
    let icon: String
    
    var body: some View {
        VStack(spacing: Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(AppColors.primary)
            
            Text(value)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            Text(label)
                .font(Typography.Caption.small)
                .foregroundColor(AppColors.textTertiary)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        MapView(viewModel: DiscoveryViewModel())
            .navigationTitle("Discover")
            .navigationBarTitleDisplayMode(.inline)
    }
}
