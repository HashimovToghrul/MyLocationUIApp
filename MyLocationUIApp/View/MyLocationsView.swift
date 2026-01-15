//
//  MyLocationsView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData
import MapKit
import UIKit

struct MyLocationsView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var viewModel = LocationViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    @State private var showShareSheet = false
    @State private var locationToShare: LocationModel?
    @State private var showAddToFolder = false
    @State private var selectedLocationForFolder: LocationModel?
    @StateObject private var folderViewModel = FolderViewModel()
    @State private var searchText = ""
    @State private var hasAppeared = false
    
    // Use filtered locations from viewModel instead of @Query
    private var savedLocations: [LocationModel] {
        viewModel.savedLocations
    }
    
    // Filter locations based on search text
    private var filteredLocations: [LocationModel] {
        if searchText.isEmpty {
            return savedLocations
        }
        return savedLocations.filter { location in
            location.name.localizedCaseInsensitiveContains(searchText) ||
            (location.folder?.name.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
    
    // Share only coordinates (no personal data)
    private func shareLocation(_ location: LocationModel) {
        locationToShare = location
        showShareSheet = true
    }
    
    private var locationCoordinatesString: String {
        guard let location = locationToShare else { return "" }
        return String(format: "%.6f, %.6f", location.latitude, location.longitude)
    }
    
    var body: some View {
        Group {
            if filteredLocations.isEmpty && !searchText.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("no_search_results".localized)
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("try_different_search".localized)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 60)
            } else if savedLocations.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "mappin.slash")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("no_locations_saved".localized)
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("tap_add_location_first".localized)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.top, 60)
            } else {
                List {
                    ForEach(filteredLocations) { location in
                        NavigationLink(destination: LocationDetailView(location: location)) {
                            LocationRowView(location: location)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            // Delete action
                            Button(role: .destructive) {
                                viewModel.deleteLocation(location, context: modelContext)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            
                            // Share action
                            Button {
                                shareLocation(location)
                            } label: {
                                Label("share".localized, systemImage: "square.and.arrow.up")
                            }
                            .tint(.blue)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            // Add to folder action
                            Button {
                                // Preload folders before showing sheet
                                folderViewModel.authViewModel = authViewModel
                                folderViewModel.loadFolders(context: modelContext)
                                selectedLocationForFolder = location
                                showAddToFolder = true
                            } label: {
                                Label("add_to_folder".localized, systemImage: "folder.badge.plus")
                            }
                            .tint(.green)
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("my_locations_title".localized)
        .localized()
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $searchText, prompt: "search_locations".localized)
            .transaction { transaction in
                // Disable animations during initial view appearance
                if !hasAppeared {
                    transaction.animation = nil
                }
            }
            .onAppear {
                // Mark as appeared after initial render to allow animations on subsequent interactions
                DispatchQueue.main.async {
                    hasAppeared = true
                }
                
                viewModel.authViewModel = authViewModel
                // Load locations filtered by user
                viewModel.loadSavedLocations(context: modelContext)
                
                // Sync from Firebase and sync pending locations if user is signed in
                if authViewModel.isUserSignedIn {
                    Task {
                        // First, sync locations from Firebase to local storage
                        do {
                            try await FirebaseSyncService.shared.syncFromFirebase(context: modelContext)
                        } catch {
                            print("Failed to sync from Firebase: \(error.localizedDescription)")
                        }
                        
                        // Then sync pending locations to Firebase
                        FirebaseSyncService.shared.syncPendingLocations(context: modelContext)
                        
                        // Reload locations after sync
                        await MainActor.run {
                            viewModel.loadSavedLocations(context: modelContext)
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .networkConnected)) { _ in
                // Sync when network is restored
                if authViewModel.isUserSignedIn {
                    FirebaseSyncService.shared.syncPendingLocations(context: modelContext)
                    viewModel.loadSavedLocations(context: modelContext)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .userDidSignOut)) { _ in
                // Reload locations when user signs out (to show only local locations)
                viewModel.loadSavedLocations(context: modelContext)
            }
            .onReceive(NotificationCenter.default.publisher(for: .userDidSignIn)) { _ in
                // Sync local data to Firebase and then sync from Firebase when user signs in
                Task {
                    // First, sync all local-only data (userId = nil) to Firebase
                    // This updates userId immediately, making locations visible
                    await FirebaseSyncService.shared.syncLocalDataToFirebase(context: modelContext)
                    
                    // Reload locations immediately after userId is updated
                    await MainActor.run {
                        viewModel.loadSavedLocations(context: modelContext)
                    }
                    
                    // Then, sync from Firebase to get any cloud data
                    do {
                        try await FirebaseSyncService.shared.syncFromFirebase(context: modelContext)
                        await MainActor.run {
                            viewModel.loadSavedLocations(context: modelContext)
                        }
                    } catch {
                        print("Failed to sync from Firebase after sign in: \(error.localizedDescription)")
                    }
                }
            }
            .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
                // Reload locations when authentication state changes
                viewModel.loadSavedLocations(context: modelContext)
                
                // If user just signed in, sync local data to Firebase and then sync from Firebase
                if newValue && !oldValue {
                    Task {
                        // First, sync all local-only data (userId = nil) to Firebase
                        // This updates userId immediately, making locations visible
                        await FirebaseSyncService.shared.syncLocalDataToFirebase(context: modelContext)
                        
                        // Reload locations immediately after userId is updated
                        await MainActor.run {
                            viewModel.loadSavedLocations(context: modelContext)
                        }
                        
                        // Then, sync from Firebase to get any cloud data
                        do {
                            try await FirebaseSyncService.shared.syncFromFirebase(context: modelContext)
                            await MainActor.run {
                                viewModel.loadSavedLocations(context: modelContext)
                            }
                        } catch {
                            print("Failed to sync from Firebase after sign in: \(error.localizedDescription)")
                        }
                    }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(activityItems: [locationCoordinatesString])
            }
            .sheet(isPresented: $showAddToFolder) {
                if let location = selectedLocationForFolder {
                    AddToFolderView(location: location, folderViewModel: folderViewModel)
                }
            }
        }
    }
    


#Preview {
    NavigationStack {
        MyLocationsView()
    }
    .modelContainer(for: LocationModel.self, inMemory: true)
}
