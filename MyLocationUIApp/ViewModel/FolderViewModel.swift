//
//  FolderViewModel.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import SwiftData
import Combine

@MainActor
class FolderViewModel: ObservableObject {
    @Published var folders: [FolderModel] = []
    @Published var errorMessage: String?
    
    private let syncService = FirebaseSyncService.shared
    private let networkMonitor = NetworkMonitor.shared
    var authViewModel: AuthenticationViewModel?
    
    func loadFolders(context: ModelContext) {
        let currentUserId = authViewModel?.userId
        
        let descriptor: FetchDescriptor<FolderModel>
        if let userId = currentUserId {
            // User is logged in: ONLY show their folders (strict isolation)
            descriptor = FetchDescriptor<FolderModel>(
                predicate: #Predicate<FolderModel> { $0.userId == userId },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        } else {
            // User is not logged in: only show local-only folders (no userId)
            descriptor = FetchDescriptor<FolderModel>(
                predicate: #Predicate<FolderModel> { $0.userId == nil },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        }
        
        do {
            folders = try context.fetch(descriptor)
        } catch {
            errorMessage = "Failed to load folders: \(error.localizedDescription)"
        }
    }
    
    func createFolder(name: String, context: ModelContext) {
        let isUserSignedIn = authViewModel?.isUserSignedIn ?? false
        let userId = isUserSignedIn ? authViewModel?.userId : nil
        // needsSync should be true if user is signed in but NOT connected (will sync when connection is restored)
        let needsSync = isUserSignedIn && !networkMonitor.isConnected
        
        let folder = FolderModel(
            name: name,
            timestamp: Date(),
            userId: userId,
            needsSync: needsSync
        )
        
        context.insert(folder)
        
        do {
            try context.save()
            loadFolders(context: context)
            
            // Save to Firebase if user is signed in and online
            if isUserSignedIn, let userId = userId {
                if networkMonitor.isConnected {
                    Task {
                        do {
                            try await syncService.saveFolderToFirebase(folder, userId: userId, context: context)
                            // Mark as synced
                            folder.needsSync = false
                            try context.save()
                        } catch {
                            // Mark as needing sync for later (sync failed)
                            folder.needsSync = true
                            try context.save()
                        }
                    }
                }
                // If offline, needsSync is already set to true in the initializer
            }
        } catch {
            errorMessage = "Failed to create folder: \(error.localizedDescription)"
        }
    }
    
    func deleteFolder(_ folder: FolderModel, context: ModelContext) {
        // Remove folder assignment from all locations
        if let locations = folder.locations {
            for location in locations {
                location.folder = nil
            }
        }
        
        context.delete(folder)
        
        do {
            try context.save()
            loadFolders(context: context)
            
            // Delete from Firebase if user is signed in
            if let userId = authViewModel?.userId, let firebaseId = folder.firebaseId {
                if networkMonitor.isConnected {
                    Task {
                        do {
                            try await syncService.deleteFolderFromFirebase(folderId: firebaseId, userId: userId)
                        } catch {
                            print("Failed to delete folder from Firebase: \(error.localizedDescription)")
                        }
                    }
                }
            }
        } catch {
            errorMessage = "Failed to delete folder: \(error.localizedDescription)"
        }
    }
    
    func addLocationToFolder(_ location: LocationModel, folder: FolderModel, context: ModelContext) {
        location.folder = folder
        
        do {
            try context.save()
            
            // Sync to Firebase if user is signed in
            if let userId = authViewModel?.userId {
                if networkMonitor.isConnected {
                    Task {
                        do {
                            try await syncService.updateLocationFolderInFirebase(location, userId: userId)
                        } catch {
                            print("Failed to update location folder in Firebase: \(error.localizedDescription)")
                        }
                    }
                }
            }
        } catch {
            errorMessage = "Failed to add location to folder: \(error.localizedDescription)"
        }
    }
    
    func removeLocationFromFolder(_ location: LocationModel, context: ModelContext) {
        location.folder = nil
        
        do {
            try context.save()
            
            // Sync to Firebase if user is signed in
            if let userId = authViewModel?.userId {
                if networkMonitor.isConnected {
                    Task {
                        do {
                            try await syncService.updateLocationFolderInFirebase(location, userId: userId)
                        } catch {
                            print("Failed to update location folder in Firebase: \(error.localizedDescription)")
                        }
                    }
                }
            }
        } catch {
            errorMessage = "Failed to remove location from folder: \(error.localizedDescription)"
        }
    }
}
