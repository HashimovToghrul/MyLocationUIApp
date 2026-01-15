//
//  FirebaseSyncService.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftData
import Combine

@MainActor
class FirebaseSyncService: ObservableObject {
    static let shared = FirebaseSyncService()
    
    private let db = Firestore.firestore()
    private let networkMonitor = NetworkMonitor.shared
    private var cancellables = Set<AnyCancellable>()
    @Published var isSyncing = false
    @Published var lastSyncDate: Date?
    
    private init() {
        // Monitor network changes and sync when connection is restored
        networkMonitor.$isConnected
            .dropFirst()
            .sink { [weak self] isConnected in
                if isConnected {
                    // Sync will be triggered when context is available
                    NotificationCenter.default.post(name: .networkConnected, object: nil)
                }
            }
            .store(in: &cancellables)
    }
    
    // Save location to Firebase using Codable
    func saveLocationToFirebase(_ location: LocationModel, userId: String) async throws {
        guard networkMonitor.isConnected else {
            // Location will be marked as needsSync in LocationViewModel
            throw NSError(domain: "NetworkError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No internet connection"])
        }
        
        let firestoreLocation = FirestoreLocation(from: location)
        let locationId = location.firebaseId ?? location.persistentModelID.hashValue.description
        
        let docRef = db.collection("users").document(userId)
            .collection("locations").document(locationId)
        
        try docRef.setData(from: firestoreLocation)
        
        // Update the firebaseId in the location model
        location.firebaseId = locationId
        
        lastSyncDate = Date()
    }
    
    // Load locations from Firebase using Codable
    func loadLocationsFromFirebase(userId: String) async throws -> [FirestoreLocation] {
        guard networkMonitor.isConnected else {
            return []
        }
        
        let snapshot = try await db.collection("users").document(userId)
            .collection("locations").getDocuments()
        
        return try snapshot.documents.compactMap { doc in
            try doc.data(as: FirestoreLocation.self)
        }
    }
    
    // Delete location from Firebase
    func deleteLocationFromFirebase(locationId: String, userId: String) async throws {
        guard networkMonitor.isConnected else {
            return
        }
        
        try await db.collection("users").document(userId)
            .collection("locations").document(locationId).delete()
    }
    
    // Get pending locations from SwiftData for current user
    func getPendingLocations(context: ModelContext, userId: String) -> [LocationModel] {
        let descriptor = FetchDescriptor<LocationModel>(
            predicate: #Predicate<LocationModel> { $0.needsSync == true && $0.userId == userId },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        do {
            return try context.fetch(descriptor)
        } catch {
            print("Failed to fetch pending locations: \(error.localizedDescription)")
            return []
        }
    }
    
    // Get pending folders from SwiftData for current user
    func getPendingFolders(context: ModelContext, userId: String) -> [FolderModel] {
        let descriptor = FetchDescriptor<FolderModel>(
            predicate: #Predicate<FolderModel> { $0.needsSync == true && $0.userId == userId },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )
        
        do {
            return try context.fetch(descriptor)
        } catch {
            print("Failed to fetch pending folders: \(error.localizedDescription)")
            return []
        }
    }
    
    // Sync pending folders from SwiftData to Firebase
    func syncPendingFolders(context: ModelContext) {
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        Task {
            do {
                let pendingFolders = getPendingFolders(context: context, userId: userId)
                
                for folder in pendingFolders {
                    try await saveFolderToFirebase(folder, userId: userId, context: context)
                    folder.needsSync = false
                    try context.save()
                }
            } catch {
                print("Failed to sync folders: \(error.localizedDescription)")
            }
        }
    }
    
    // Sync local-only data (userId = nil) to Firebase when user signs in
    func syncLocalDataToFirebase(context: ModelContext) async {
        guard let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        do {
            // Find all local-only locations (userId = nil)
            let localLocations = try context.fetch(
                FetchDescriptor<LocationModel>(
                    predicate: #Predicate<LocationModel> { $0.userId == nil }
                )
            )
            
            // Update userId and mark for sync
            for location in localLocations {
                location.userId = userId
                location.needsSync = true
            }
            
            // Find all local-only folders (userId = nil)
            let localFolders = try context.fetch(
                FetchDescriptor<FolderModel>(
                    predicate: #Predicate<FolderModel> { $0.userId == nil }
                )
            )
            
            // Update userId and mark for sync
            for folder in localFolders {
                folder.userId = userId
                folder.needsSync = true
            }
            
            // Save changes immediately so locations become visible
            try context.save()
            
            // Now sync all pending data to Firebase (if online)
            if networkMonitor.isConnected {
                // Wait for folders to sync first
                await syncPendingFoldersAsync(context: context)
                // Then sync locations
                await syncPendingLocationsAsync(context: context)
            }
        } catch {
            print("Failed to sync local data to Firebase: \(error.localizedDescription)")
        }
    }
    
    // Async version of syncPendingFolders
    private func syncPendingFoldersAsync(context: ModelContext) async {
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        do {
            let pendingFolders = getPendingFolders(context: context, userId: userId)
            
            for folder in pendingFolders {
                try await saveFolderToFirebase(folder, userId: userId, context: context)
                folder.needsSync = false
                try context.save()
            }
        } catch {
            print("Failed to sync folders: \(error.localizedDescription)")
        }
    }
    
    // Async version of syncPendingLocations
    private func syncPendingLocationsAsync(context: ModelContext) async {
        
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        isSyncing = true
        
        do {
            // Get pending locations from SwiftData for this user
            let pendingLocations = getPendingLocations(context: context, userId: userId)
            
            for location in pendingLocations {
                try await saveLocationToFirebase(location, userId: userId)
                // Mark as synced
                location.needsSync = false
                try context.save()
            }
            
            await MainActor.run {
                isSyncing = false
                lastSyncDate = Date()
            }
        } catch {
            await MainActor.run {
                isSyncing = false
                print("Sync error: \(error.localizedDescription)")
            }
        }
    }
    
    // Sync pending locations from SwiftData to Firebase
    func syncPendingLocations(context: ModelContext) {
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        isSyncing = true
        
        Task {
            do {
                // Sync folders first
                syncPendingFolders(context: context)
                
                // Get pending locations from SwiftData for this user
                let pendingLocations = getPendingLocations(context: context, userId: userId)
                
                for location in pendingLocations {
                    try await saveLocationToFirebase(location, userId: userId)
                    // Mark as synced
                    location.needsSync = false
                    try context.save()
                }
                
                await MainActor.run {
                    isSyncing = false
                    lastSyncDate = Date()
                }
            } catch {
                await MainActor.run {
                    isSyncing = false
                    print("Sync error: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // Load and sync folders from Firebase to SwiftData
    func syncFoldersFromFirebase(context: ModelContext) async throws {
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        do {
            // Load folders from Firebase
            let firestoreFolders = try await loadFoldersFromFirebase(userId: userId)
            
            // Get existing folders from SwiftData for this user only (strict isolation)
            let existingFolders = try context.fetch(
                FetchDescriptor<FolderModel>(
                    predicate: #Predicate<FolderModel> { $0.userId == userId }
                )
            )
            let existingFirebaseIds = Set(existingFolders.compactMap { $0.firebaseId })
            
            // Add new folders from Firebase that don't exist locally
            for firestoreFolder in firestoreFolders {
                if let firebaseId = firestoreFolder.id,
                   !existingFirebaseIds.contains(firebaseId) {
                    let newFolder = FolderModel(
                        name: firestoreFolder.name,
                        timestamp: firestoreFolder.timestamp,
                        userId: userId,
                        firebaseId: firebaseId,
                        needsSync: false
                    )
                    context.insert(newFolder)
                }
            }
            
            try context.save()
        } catch {
            print("Failed to sync folders from Firebase: \(error.localizedDescription)")
            throw error
        }
    }
    
    // Load and sync locations from Firebase to SwiftData
    func syncFromFirebase(context: ModelContext) async throws {
        guard networkMonitor.isConnected,
              let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        isSyncing = true
        
        do {
            // First sync folders
            try await syncFoldersFromFirebase(context: context)
            
            // Load locations from Firebase
            let firestoreLocations = try await loadLocationsFromFirebase(userId: userId)
            
            // Get existing locations from SwiftData for this user only (strict isolation)
            let existingLocations = try context.fetch(
                FetchDescriptor<LocationModel>(
                    predicate: #Predicate<LocationModel> { $0.userId == userId }
                )
            )
            let existingFirebaseIds = Set(existingLocations.compactMap { $0.firebaseId })
            
            // Get existing folders for this user only to match by firebaseId (strict isolation)
            let existingFolders = try context.fetch(
                FetchDescriptor<FolderModel>(
                    predicate: #Predicate<FolderModel> { $0.userId == userId }
                )
            )
            let folderIdMap: [String: FolderModel] = Dictionary(uniqueKeysWithValues: existingFolders.compactMap { folder in
                guard let firebaseId = folder.firebaseId else { return nil }
                return (firebaseId, folder)
            })
            
            // Add new locations from Firebase that don't exist locally
            for firestoreLocation in firestoreLocations {
                if let firebaseId = firestoreLocation.id,
                   !existingFirebaseIds.contains(firebaseId) {
                    // Create new LocationModel from FirestoreLocation
                    let locationData = firestoreLocation.toLocationModelData()
                    var folder: FolderModel? = nil
                    
                    // Match folder if location has folderId
                    if let folderId = firestoreLocation.folderId,
                       let matchedFolder = folderIdMap[folderId] {
                        folder = matchedFolder
                    }
                    
                    let newLocation = LocationModel(
                        latitude: locationData.latitude,
                        longitude: locationData.longitude,
                        timestamp: locationData.timestamp,
                        name: locationData.name,
                        needsSync: false,
                        firebaseId: firebaseId,
                        userId: userId,
                        folder: folder
                    )
                    context.insert(newLocation)
                }
            }
            
            try context.save()
            
            await MainActor.run {
                isSyncing = false
                lastSyncDate = Date()
            }
        } catch {
            await MainActor.run {
                isSyncing = false
                print("Sync from Firebase error: \(error.localizedDescription)")
            }
            throw error
        }
    }
    
    // MARK: - Folder Sync Methods
    
    // Save folder to Firebase
    func saveFolderToFirebase(_ folder: FolderModel, userId: String, context: ModelContext) async throws {
        guard networkMonitor.isConnected else {
            throw NSError(domain: "NetworkError", code: -1, userInfo: [NSLocalizedDescriptionKey: "No internet connection"])
        }
        
        let firestoreFolder = FirestoreFolder(from: folder)
        let folderId = folder.firebaseId ?? folder.persistentModelID.hashValue.description
        
        let docRef = db.collection("users").document(userId)
            .collection("folders").document(folderId)
        
        try docRef.setData(from: firestoreFolder)
        
        folder.firebaseId = folderId
        try context.save()
        lastSyncDate = Date()
    }
    
    // Load folders from Firebase
    func loadFoldersFromFirebase(userId: String) async throws -> [FirestoreFolder] {
        guard networkMonitor.isConnected else {
            return []
        }
        
        let snapshot = try await db.collection("users").document(userId)
            .collection("folders").getDocuments()
        
        return try snapshot.documents.compactMap { doc in
            try doc.data(as: FirestoreFolder.self)
        }
    }
    
    // Delete folder from Firebase
    func deleteFolderFromFirebase(folderId: String, userId: String) async throws {
        guard networkMonitor.isConnected else {
            return
        }
        
        try await db.collection("users").document(userId)
            .collection("folders").document(folderId).delete()
    }
    
    // Update location's folder assignment in Firebase
    func updateLocationFolderInFirebase(_ location: LocationModel, userId: String) async throws {
        guard networkMonitor.isConnected else {
            return
        }
        
        let locationId = location.firebaseId ?? location.persistentModelID.hashValue.description
        
        let docRef = db.collection("users").document(userId)
            .collection("locations").document(locationId)
        
        var updateData: [String: Any] = [:]
        if let folderId = location.folder?.firebaseId {
            updateData["folderId"] = folderId
        } else {
            updateData["folderId"] = FieldValue.delete()
        }
        
        try await docRef.updateData(updateData)
    }
}

