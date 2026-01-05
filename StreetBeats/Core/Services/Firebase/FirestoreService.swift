//
//  FirestoreService.swift
//  StreetBeats
//
//  Firestore database service for all CRUD operations
//  
//  Schema:
//  - users/{userId} - User profiles (musicians and listeners)
//  - performances/{performanceId} - Live and past performances
//  - tips/{tipId} - Tip transactions
//  - follows/{followerId_performerId} - Follow relationships
//
//  Note: Profile images are stored as Base64 strings directly in Firestore
//  (no Firebase Storage required)
//

import Foundation
import FirebaseFirestore
import CoreLocation
import UIKit

/// Centralized Firestore service for all database operations
class FirestoreService {
    
    // MARK: - Singleton
    static let shared = FirestoreService()
    
    // MARK: - Properties
    private let db = Firestore.firestore()
    
    // Collection references
    private var usersCollection: CollectionReference { db.collection("users") }
    private var performancesCollection: CollectionReference { db.collection("performances") }
    private var tipsCollection: CollectionReference { db.collection("tips") }
    private var followsCollection: CollectionReference { db.collection("follows") }
    
    // MARK: - Initialization
    private init() {
    }
    
    // ============================================
    // MARK: - USER OPERATIONS
    // ============================================
    
    /// Create a new user document in Firestore
    func createUser(_ user: User) async throws {
        let userData = encodeUser(user)
        try await usersCollection.document(user.id).setData(userData)
    }
    
    /// Fetch a user by ID
    func getUser(id: String) async throws -> User? {
        let document = try await usersCollection.document(id).getDocument()
        guard document.exists, let data = document.data() else {
            return nil
        }
        return decodeUser(id: id, data: data)
    }
    
    /// Update an existing user
    func updateUser(_ user: User) async throws {
        var userData = encodeUser(user)
        userData["updatedAt"] = Timestamp(date: Date())
        try await usersCollection.document(user.id).setData(userData, merge: true)
    }
    
    /// Update specific user fields
    func updateUserFields(userId: String, fields: [String: Any]) async throws {
        var updateFields = fields
        updateFields["updatedAt"] = Timestamp(date: Date())
        try await usersCollection.document(userId).updateData(updateFields)
    }
    
    /// Update user profile image (Base64)
    /// - Parameters:
    ///   - userId: User's ID
    ///   - image: UIImage to upload (will be compressed and encoded)
    func updateProfileImage(userId: String, image: UIImage) async throws {
        guard let base64String = ImageHelper.compressAndEncode(image: image) else {
            throw FirestoreError.imageCompressionFailed
        }
        
        try await usersCollection.document(userId).updateData([
            "profileImageBase64": base64String,
            "updatedAt": Timestamp(date: Date())
        ])
    }
    
    /// Remove user profile image
    func removeProfileImage(userId: String) async throws {
        try await usersCollection.document(userId).updateData([
            "profileImageBase64": FieldValue.delete(),
            "updatedAt": Timestamp(date: Date())
        ])
    }
    
    /// Listen to user changes in real-time
    func listenToUser(id: String, completion: @escaping (User?) -> Void) -> ListenerRegistration {
        return usersCollection.document(id).addSnapshotListener { snapshot, error in
            guard let document = snapshot, document.exists, let data = document.data() else {
                completion(nil)
                return
            }
            let user = self.decodeUser(id: id, data: data)
            completion(user)
        }
    }
    
    /// Get all musicians (performers)
    func getMusicians(limit: Int = 50) async throws -> [User] {
        let snapshot = try await usersCollection
            .whereField("role", isEqualTo: "musician")
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodeUser(id: doc.documentID, data: doc.data())
        }
    }
    
    /// Search musicians by name or stage name
    func searchMusicians(query: String, limit: Int = 20) async throws -> [User] {
        let snapshot = try await usersCollection
            .whereField("role", isEqualTo: "musician")
            .limit(to: 100)
            .getDocuments()
        
        let lowercasedQuery = query.lowercased()
        return snapshot.documents.compactMap { doc -> User? in
            guard let user = decodeUser(id: doc.documentID, data: doc.data()) else { return nil }
            
            if user.displayName.lowercased().contains(lowercasedQuery) ||
               user.stageName?.lowercased().contains(lowercasedQuery) == true {
                return user
            }
            return nil
        }.prefix(limit).map { $0 }
    }

    
    // ============================================
    // MARK: - PERFORMANCE OPERATIONS
    // ============================================
    
    /// Create a new performance (Go Live)
    func createPerformance(_ performance: Performance) async throws -> String {
        let performanceData = encodePerformance(performance)
        let docRef = try await performancesCollection.addDocument(data: performanceData)
        return docRef.documentID
    }
    
    /// Create performance with specific ID
    func createPerformance(_ performance: Performance, withId id: String) async throws {
        let performanceData = encodePerformance(performance)
        try await performancesCollection.document(id).setData(performanceData)
    }
    
    /// Update a performance
    func updatePerformance(_ performance: Performance) async throws {
        var performanceData = encodePerformance(performance)
        performanceData["updatedAt"] = Timestamp(date: Date())
        try await performancesCollection.document(performance.id).setData(performanceData, merge: true)
    }
    
    /// End a performance (set isLive to false)
    func endPerformance(id: String) async throws {
        try await performancesCollection.document(id).updateData([
            "isLive": false,
            "endTime": Timestamp(date: Date()),
            "updatedAt": Timestamp(date: Date())
        ])
    }
    
    /// Get a specific performance by ID
    func getPerformance(id: String) async throws -> Performance? {
        let document = try await performancesCollection.document(id).getDocument()
        guard document.exists, let data = document.data() else {
            return nil
        }
        return decodePerformance(id: id, data: data)
    }
    
    /// Fetch all live performances (enriched with performer profile images)
    func getLivePerformances() async throws -> [Performance] {
        let snapshot = try await performancesCollection
            .whereField("isLive", isEqualTo: true)
            .order(by: "startTime", descending: true)
            .getDocuments()
        
        let performances = snapshot.documents.compactMap { doc in
            decodePerformance(id: doc.documentID, data: doc.data())
        }
        
        // Enrich performances with performer profile images
        return await enrichPerformancesWithProfileImages(performances)
    }
    
    /// Fetch live performances filtered by genre
    func getLivePerformances(genre: MusicGenre) async throws -> [Performance] {
        let snapshot = try await performancesCollection
            .whereField("isLive", isEqualTo: true)
            .whereField("genre", isEqualTo: genre.rawValue)
            .order(by: "startTime", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodePerformance(id: doc.documentID, data: doc.data())
        }
    }
    
    /// Fetch performances for a specific performer
    func getPerformances(forPerformerId performerId: String, limit: Int = 20) async throws -> [Performance] {
        let snapshot = try await performancesCollection
            .whereField("performerId", isEqualTo: performerId)
            .order(by: "startTime", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodePerformance(id: doc.documentID, data: doc.data())
        }
    }
    
    /// Listen to live performances in real-time (enriched with performer profile images)
    func listenToLivePerformances(completion: @escaping ([Performance]) -> Void) -> ListenerRegistration {
        return performancesCollection
            .whereField("isLive", isEqualTo: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self = self, let documents = snapshot?.documents else {
                    completion([])
                    return
                }
                
                let performances = documents.compactMap { doc in
                    self.decodePerformance(id: doc.documentID, data: doc.data())
                }
                
                // Enrich with profile images asynchronously
                Task {
                    let enrichedPerformances = await self.enrichPerformancesWithProfileImages(performances)
                    await MainActor.run {
                        completion(enrichedPerformances)
                    }
                }
            }
    }
    
    /// Helper to enrich performances with performer profile images
    private func enrichPerformancesWithProfileImages(_ performances: [Performance]) async -> [Performance] {
        guard !performances.isEmpty else { return performances }
        
        let performerIds = Array(Set(performances.map { $0.performerId }))
        var performerImages: [String: String] = [:]
        
        do {
            let chunks = performerIds.chunked(into: 10)
            
            for chunk in chunks {
                let userSnapshot = try await usersCollection
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()
                
                for doc in userSnapshot.documents {
                    if let imageBase64 = doc.data()["profileImageBase64"] as? String {
                        performerImages[doc.documentID] = imageBase64
                    }
                }
            }
        } catch {
            print("[FirestoreService] Error fetching performer images: \(error)")
            return performances
        }
        
        // Update performances with profile images
        return performances.map { performance in
            var updated = performance
            if updated.performerProfileImageBase64 == nil,
               let profileImage = performerImages[performance.performerId] {
                updated.performerProfileImageBase64 = profileImage
            }
            return updated
        }
    }
    
    /// Helper to enrich tips with sender profile images
    func enrichTipsWithSenderProfileImages(_ tips: [Tip]) async -> [Tip] {
        guard !tips.isEmpty else { return tips }
        
        let senderIds = Array(Set(tips.map { $0.senderId }))
        var senderImages: [String: String] = [:]
        
        do {
            let chunks = senderIds.chunked(into: 10)
            
            for chunk in chunks {
                let userSnapshot = try await usersCollection
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()
                
                for doc in userSnapshot.documents {
                    if let imageBase64 = doc.data()["profileImageBase64"] as? String {
                        senderImages[doc.documentID] = imageBase64
                    }
                }
            }
        } catch {
            print("[FirestoreService] Error fetching sender images: \(error)")
            return tips
        }
        
        // Update tips with sender profile images
        return tips.map { tip in
            var updated = tip
            if updated.senderProfileImageBase64 == nil,
               let profileImage = senderImages[tip.senderId] {
                updated.senderProfileImageBase64 = profileImage
            }
            return updated
        }
    }
    
    /// Increment viewer count for a performance
    func incrementViewerCount(performanceId: String) async throws {
        try await performancesCollection.document(performanceId).updateData([
            "viewerCount": FieldValue.increment(Int64(1))
        ])
    }
    
    /// Decrement viewer count for a performance
    func decrementViewerCount(performanceId: String) async throws {
        try await performancesCollection.document(performanceId).updateData([
            "viewerCount": FieldValue.increment(Int64(-1))
        ])
    }
    
    /// Get active performance for a performer (if any)
    func getActivePerformance(forPerformerId performerId: String) async throws -> Performance? {
        let snapshot = try await performancesCollection
            .whereField("performerId", isEqualTo: performerId)
            .whereField("isLive", isEqualTo: true)
            .limit(to: 1)
            .getDocuments()
        
        guard let doc = snapshot.documents.first else { return nil }
        return decodePerformance(id: doc.documentID, data: doc.data())
    }

    
    // ============================================
    // MARK: - TIP OPERATIONS
    // ============================================
    
    /// Create a new tip with individual parameters
    func createTip(
        amount: Double,
        senderId: String,
        senderName: String,
        receiverId: String,
        receiverName: String,
        performanceId: String? = nil,
        message: String? = nil
    ) async throws {
        let tip = Tip(
            id: UUID().uuidString,
            amount: amount,
            senderId: senderId,
            senderName: senderName,
            performerId: receiverId,
            performerName: receiverName,
            performanceId: performanceId,
            message: message,
            timestamp: Date(),
            status: .completed,
            stripePaymentIntentId: nil
        )
        try await createTip(tip)
    }
    
    /// Create a new tip from Tip object
    func createTip(_ tip: Tip) async throws {
        let tipData = encodeTip(tip)
        try await tipsCollection.document(tip.id).setData(tipData)
        do {
            // Try to increment existing totalEarnings
            try await usersCollection.document(tip.performerId).updateData([
                "totalEarnings": FieldValue.increment(tip.amount)
            ])
        } catch let error as NSError {
            do {
                // Get current earnings first
                let doc = try await usersCollection.document(tip.performerId).getDocument()
                let currentEarnings = doc.data()?["totalEarnings"] as? Double ?? 0.0
                let newEarnings = currentEarnings + tip.amount
                
                try await usersCollection.document(tip.performerId).setData([
                    "totalEarnings": newEarnings
                ], merge: true)
            } catch {
                throw error
            }
        }
        
        // Update performance total tips if applicable
        if let performanceId = tip.performanceId, !performanceId.isEmpty {
            do {
                try await performancesCollection.document(performanceId).updateData([
                    "totalTips": FieldValue.increment(tip.amount)
                ])
            } catch {
            }
        }
    }
    
    /// Get a specific tip by ID
    func getTip(id: String) async throws -> Tip? {
        let document = try await tipsCollection.document(id).getDocument()
        guard document.exists, let data = document.data() else {
            return nil
        }
        return decodeTip(data: data)
    }
    
    /// Get tips received by a performer
    func getTipsReceived(performerId: String, limit: Int = 50) async throws -> [Tip] {
        let snapshot = try await tipsCollection
            .whereField("performerId", isEqualTo: performerId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodeTip(data: doc.data())
        }
    }
    
    /// Get tips sent by a listener
    func getTipsSent(senderId: String, limit: Int = 50) async throws -> [Tip] {
        let snapshot = try await tipsCollection
            .whereField("senderId", isEqualTo: senderId)
            .order(by: "timestamp", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodeTip(data: doc.data())
        }
    }
    
    /// Get tips for a specific performance
    func getTips(forPerformanceId performanceId: String) async throws -> [Tip] {
        let snapshot = try await tipsCollection
            .whereField("performanceId", isEqualTo: performanceId)
            .order(by: "timestamp", descending: true)
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            decodeTip(data: doc.data())
        }
    }
    
    /// Update tip status (called after Stripe webhook)
    func updateTipStatus(tipId: String, status: Tip.TipStatus, stripePaymentIntentId: String? = nil) async throws {
        var updateData: [String: Any] = ["status": status.rawValue]
        if let intentId = stripePaymentIntentId {
            updateData["stripePaymentIntentId"] = intentId
        }
        try await tipsCollection.document(tipId).updateData(updateData)
    }
    
    /// Listen to tips for a performer in real-time
    func listenToTips(performerId: String, completion: @escaping ([Tip]) -> Void) -> ListenerRegistration {
        return tipsCollection
            .whereField("performerId", isEqualTo: performerId)
            .order(by: "timestamp", descending: true)
            .limit(to: 20)
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else {
                    completion([])
                    return
                }
                let tips = documents.compactMap { doc in
                    self.decodeTip(data: doc.data())
                }
                completion(tips)
            }
    }
    
    // ============================================
    // MARK: - FOLLOW OPERATIONS
    // ============================================
    
    /// Follow a performer
    func followPerformer(followerId: String, performerId: String) async throws {
        let followId = "\(followerId)_\(performerId)"
        
        // Create follow document
        try await followsCollection.document(followId).setData([
            "followerId": followerId,
            "performerId": performerId,
            "createdAt": Timestamp(date: Date())
        ])
        
        // Update performer's follower count
        try await usersCollection.document(performerId).updateData([
            "followerCount": FieldValue.increment(Int64(1))
        ])
        
        // Add to listener's following array
        try await usersCollection.document(followerId).updateData([
            "following": FieldValue.arrayUnion([performerId])
        ])
    }
    
    /// Unfollow a performer
    func unfollowPerformer(followerId: String, performerId: String) async throws {
        let followId = "\(followerId)_\(performerId)"
        
        // Delete follow document
        try await followsCollection.document(followId).delete()
        
        // Update performer's follower count
        try await usersCollection.document(performerId).updateData([
            "followerCount": FieldValue.increment(Int64(-1))
        ])
        
        // Remove from listener's following array
        try await usersCollection.document(followerId).updateData([
            "following": FieldValue.arrayRemove([performerId])
        ])
    }
    
    /// Check if a user is following a performer
    func isFollowing(followerId: String, performerId: String) async throws -> Bool {
        let followId = "\(followerId)_\(performerId)"
        let document = try await followsCollection.document(followId).getDocument()
        return document.exists
    }
    
    /// Get all performers a user is following
    func getFollowing(userId: String) async throws -> [User] {
        guard let user = try await getUser(id: userId),
              let followingIds = user.following, !followingIds.isEmpty else {
            return []
        }
        
        var allFollowing: [User] = []
        let chunks = followingIds.chunked(into: 10)
        
        for chunk in chunks {
            let snapshot = try await usersCollection
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()
            
            let users = snapshot.documents.compactMap { doc in
                self.decodeUser(id: doc.documentID, data: doc.data())
            }
            allFollowing.append(contentsOf: users)
        }
        
        return allFollowing
    }
    
    /// Get all followers of a performer
    func getFollowers(performerId: String, limit: Int = 50) async throws -> [User] {
        let snapshot = try await followsCollection
            .whereField("performerId", isEqualTo: performerId)
            .order(by: "createdAt", descending: true)
            .limit(to: limit)
            .getDocuments()
        
        let followerIds = snapshot.documents.compactMap { doc -> String? in
            doc.data()["followerId"] as? String
        }
        
        guard !followerIds.isEmpty else { return [] }
        
        var followers: [User] = []
        let chunks = followerIds.chunked(into: 10)
        
        for chunk in chunks {
            let userSnapshot = try await usersCollection
                .whereField(FieldPath.documentID(), in: chunk)
                .getDocuments()
            
            let users = userSnapshot.documents.compactMap { doc in
                self.decodeUser(id: doc.documentID, data: doc.data())
            }
            followers.append(contentsOf: users)
        }
        
        return followers
    }
    
    /// Get follower count for a performer
    func getFollowerCount(performerId: String) async throws -> Int {
        let snapshot = try await followsCollection
            .whereField("performerId", isEqualTo: performerId)
            .count
            .getAggregation(source: .server)
        
        return Int(truncating: snapshot.count)
    }
    
    /// Get followed performers (returns User objects for all performers a listener follows)
    func getFollowedPerformers(for listenerId: String) async throws -> [User] {
        return try await getFollowing(userId: listenerId)
    }
    
    // ============================================
    // MARK: - CONVENIENCE METHODS
    // ============================================
    
    /// Get performances for a user (alias for getPerformances(forPerformerId:))
    func getPerformances(for userId: String, limit: Int = 20) async throws -> [Performance] {
        return try await getPerformances(forPerformerId: userId, limit: limit)
    }

    
    // ============================================
    // MARK: - ENCODING HELPERS
    // ============================================
    
    /// Encode User to Firestore document
    private func encodeUser(_ user: User) -> [String: Any] {
        var data: [String: Any] = [
            "email": user.email,
            "displayName": user.displayName,
            "role": user.role.rawValue,
            "createdAt": Timestamp(date: user.createdAt),
            "updatedAt": Timestamp(date: user.updatedAt)
        ]
        
        // Profile image as Base64
        if let profileImageBase64 = user.profileImageBase64 {
            data["profileImageBase64"] = profileImageBase64
        }
        
        // Musician-specific fields
        if let stageName = user.stageName {
            data["stageName"] = stageName
        }
        if let bio = user.bio {
            data["bio"] = bio
        }
        if let genre = user.genre {
            data["genre"] = genre.rawValue
        }
        if let socialLinks = user.socialLinks {
            data["socialLinks"] = encodeSocialLinks(socialLinks)
        }
        if let totalEarnings = user.totalEarnings {
            data["totalEarnings"] = totalEarnings
        }
        if let followerCount = user.followerCount {
            data["followerCount"] = followerCount
        }
        if let stripeAccountId = user.stripeAccountId {
            data["stripeAccountId"] = stripeAccountId
        }
        
        // Listener-specific fields
        if let following = user.following {
            data["following"] = following
        }
        if let favoriteGenres = user.favoriteGenres {
            data["favoriteGenres"] = favoriteGenres.map { $0.rawValue }
        }
        
        return data
    }
    
    private func encodeSocialLinks(_ links: SocialLinks) -> [String: Any] {
        var data: [String: Any] = [:]
        if let instagram = links.instagram { data["instagram"] = instagram }
        if let youtube = links.youtube { data["youtube"] = youtube }
        if let spotify = links.spotify { data["spotify"] = spotify }
        if let soundcloud = links.soundcloud { data["soundcloud"] = soundcloud }
        if let website = links.website { data["website"] = website }
        return data
    }
    
    /// Encode Performance to Firestore document
    private func encodePerformance(_ performance: Performance) -> [String: Any] {
        var data: [String: Any] = [
            "performerId": performance.performerId,
            "performerName": performance.performerName,
            "title": performance.title,
            "location": GeoPoint(
                latitude: performance.location.coordinate.latitude,
                longitude: performance.location.coordinate.longitude
            ),
            "startTime": Timestamp(date: performance.startTime),
            "isLive": performance.isLive,
            "viewerCount": performance.viewerCount,
            "totalTips": performance.totalTips,
            "createdAt": Timestamp(date: performance.createdAt),
            "updatedAt": Timestamp(date: performance.updatedAt)
        ]
        
        if let description = performance.description {
            data["description"] = description
        }
        if let genre = performance.genre {
            data["genre"] = genre.rawValue
        }
        if let address = performance.address {
            data["address"] = address
        }
        if let endTime = performance.endTime {
            data["endTime"] = Timestamp(date: endTime)
        }
        if let profileImage = performance.performerProfileImageBase64 {
            data["performerProfileImageBase64"] = profileImage
        }
        
        return data
    }
    
    /// Encode Tip to Firestore document
    private func encodeTip(_ tip: Tip) -> [String: Any] {
        var data: [String: Any] = [
            "id": tip.id,
            "amount": tip.amount,
            "senderId": tip.senderId,
            "senderName": tip.senderName,
            "performerId": tip.performerId,
            "performerName": tip.performerName,
            "timestamp": Timestamp(date: tip.timestamp),
            "status": tip.status.rawValue
        ]
        
        if let performanceId = tip.performanceId {
            data["performanceId"] = performanceId
        }
        if let message = tip.message {
            data["message"] = message
        }
        if let stripePaymentIntentId = tip.stripePaymentIntentId {
            data["stripePaymentIntentId"] = stripePaymentIntentId
        }
        
        return data
    }
    
    // ============================================
    // MARK: - DECODING HELPERS
    // ============================================
    
    /// Decode Firestore document to User
    private func decodeUser(id: String, data: [String: Any]) -> User? {
        guard let email = data["email"] as? String,
              let displayName = data["displayName"] as? String,
              let roleString = data["role"] as? String,
              let role = UserRole(rawValue: roleString) else {
            return nil
        }
        
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        
        // Decode social links
        var socialLinks: SocialLinks?
        if let linksData = data["socialLinks"] as? [String: Any] {
            socialLinks = SocialLinks(
                instagram: linksData["instagram"] as? String,
                youtube: linksData["youtube"] as? String,
                spotify: linksData["spotify"] as? String,
                soundcloud: linksData["soundcloud"] as? String,
                website: linksData["website"] as? String
            )
        }
        
        // Decode favorite genres
        var favoriteGenres: [MusicGenre]?
        if let genreStrings = data["favoriteGenres"] as? [String] {
            favoriteGenres = genreStrings.compactMap { MusicGenre(rawValue: $0) }
        }
        
        return User(
            id: id,
            email: email,
            displayName: displayName,
            role: role,
            createdAt: createdAt,
            updatedAt: updatedAt,
            profileImageBase64: data["profileImageBase64"] as? String,
            stageName: data["stageName"] as? String,
            bio: data["bio"] as? String,
            genre: (data["genre"] as? String).flatMap { MusicGenre(rawValue: $0) },
            socialLinks: socialLinks,
            totalEarnings: data["totalEarnings"] as? Double,
            followerCount: data["followerCount"] as? Int,
            stripeAccountId: data["stripeAccountId"] as? String,
            following: data["following"] as? [String],
            favoriteGenres: favoriteGenres
        )
    }
    
    /// Decode Firestore document to Performance
    private func decodePerformance(id: String, data: [String: Any]) -> Performance? {
        guard let performerId = data["performerId"] as? String,
              let performerName = data["performerName"] as? String,
              let title = data["title"] as? String,
              let geoPoint = data["location"] as? GeoPoint,
              let startTimeStamp = data["startTime"] as? Timestamp else {
            return nil
        }
        
        let location = CLLocation(latitude: geoPoint.latitude, longitude: geoPoint.longitude)
        let startTime = startTimeStamp.dateValue()
        let endTime = (data["endTime"] as? Timestamp)?.dateValue()
        let createdAt = (data["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        let updatedAt = (data["updatedAt"] as? Timestamp)?.dateValue() ?? Date()
        
        return Performance(
            id: id,
            performerId: performerId,
            performerName: performerName,
            performerProfileImageBase64: data["performerProfileImageBase64"] as? String,
            title: title,
            description: data["description"] as? String,
            genre: (data["genre"] as? String).flatMap { MusicGenre(rawValue: $0) },
            location: location,
            address: data["address"] as? String,
            startTime: startTime,
            endTime: endTime,
            isLive: data["isLive"] as? Bool ?? false,
            viewerCount: data["viewerCount"] as? Int ?? 0,
            totalTips: data["totalTips"] as? Double ?? 0,
            distance: nil,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
    
    /// Decode Firestore document to Tip
    private func decodeTip(data: [String: Any]) -> Tip? {
        guard let id = data["id"] as? String,
              let amount = data["amount"] as? Double,
              let senderId = data["senderId"] as? String,
              let senderName = data["senderName"] as? String,
              let performerId = data["performerId"] as? String,
              let performerName = data["performerName"] as? String,
              let timestamp = data["timestamp"] as? Timestamp,
              let statusString = data["status"] as? String,
              let status = Tip.TipStatus(rawValue: statusString) else {
            return nil
        }
        
        return Tip(
            id: id,
            amount: amount,
            senderId: senderId,
            senderName: senderName,
            senderProfileImageBase64: data["senderProfileImageBase64"] as? String,
            performerId: performerId,
            performerName: performerName,
            performanceId: data["performanceId"] as? String,
            message: data["message"] as? String,
            timestamp: timestamp.dateValue(),
            status: status,
            stripePaymentIntentId: data["stripePaymentIntentId"] as? String
        )
    }
}

// ============================================
// MARK: - ERRORS
// ============================================

enum FirestoreError: LocalizedError {
    case imageCompressionFailed
    case documentNotFound
    case encodingFailed
    case decodingFailed
    
    var errorDescription: String? {
        switch self {
        case .imageCompressionFailed:
            return "Failed to compress image. Please try a smaller image."
        case .documentNotFound:
            return "Document not found."
        case .encodingFailed:
            return "Failed to encode data."
        case .decodingFailed:
            return "Failed to decode data."
        }
    }
}

// ============================================
// MARK: - ARRAY EXTENSION
// ============================================

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}
