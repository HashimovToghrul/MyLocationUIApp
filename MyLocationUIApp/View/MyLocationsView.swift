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
    @State private var editMode: EditMode = .inactive
    @State private var hasAppeared = false
    
    // Use filtered locations from viewModel instead of @Query
    private var savedLocations: [LocationModel] {
        viewModel.savedLocations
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
            if savedLocations.isEmpty {
                VStack(spacing: 20) {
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
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(savedLocations) { location in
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
                            
                            // Share action (only when not in edit mode)
                            if editMode == .inactive {
                                Button {
                                    shareLocation(location)
                                } label: {
                                    Label("share".localized, systemImage: "square.and.arrow.up")
                                }
                                .tint(.blue)
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            // Add to folder action (only when not in edit mode)
                            if editMode == .inactive {
                                Button {
                                    showAddToFolder = true
                                    selectedLocationForFolder = location
                                } label: {
                                    Label("add_to_folder".localized, systemImage: "folder.badge.plus")
                                }
                                .tint(.green)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            let location = savedLocations[index]
                            viewModel.deleteLocation(location, context: modelContext)
                        }
                    }
                }
            }
        }
        .navigationTitle("my_locations_title".localized)
        .localized()
        .navigationBarTitleDisplayMode(.large)
        .environment(\.editMode, $editMode)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    editMode = editMode == .active ? .inactive : .active
                }) {
                    Text(editMode == .active ? "done".localized : "edit".localized)
                }
                .disabled(savedLocations.isEmpty)
            }
        }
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
        .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
            // Reload locations when authentication state changes
            viewModel.loadSavedLocations(context: modelContext)
            
            // If user just signed in, sync from Firebase
            if newValue && !oldValue {
                Task {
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
                AddToFolderView(location: location)
            }
        }
    }
}

struct LocationRowView: View {
    let location: LocationModel
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text(location.name)
                    .font(.headline)
                
                Text(location.timestamp, format: .dateTime)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let folder = location.folder {
                    HStack(spacing: 4) {
                        Image(systemName: "folder.fill")
                            .font(.caption2)
                            .foregroundColor(.blue)
                        Text(folder.name)
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                    .padding(.top, 2)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct LocationDetailView: View {
    let location: LocationModel
    @State private var cameraPosition: MapCameraPosition
    @State private var showShareSheet = false
    @State private var showAddToFolder = false
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var folderViewModel = FolderViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    init(location: LocationModel) {
        self.location = location
        _cameraPosition = State(initialValue: .camera(
            MapCamera(
                centerCoordinate: location.coordinate,
                distance: 1000
            )
        ))
    }
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Map fills most of the available space
                Map(position: $cameraPosition) {
                    Annotation(location.name, coordinate: location.coordinate) {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundColor(.red)
                            .font(.title)
                    }
                }
                .frame(height: geometry.size.height * 0.6)
                
                // Content section - takes remaining space
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Location name
                        Text(location.name)
                            .font(.title2)
                            .fontWeight(.bold)
                            .padding(.top, 8)
                        
                        // Location details
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\("latitude".localized): \(location.latitude, specifier: "%.6f")")
                                .font(.subheadline)
                            Text("\("longitude".localized): \(location.longitude, specifier: "%.6f")")
                                .font(.subheadline)
                            Text("\("saved".localized): \(location.timestamp, format: .dateTime)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        
                        // Action Buttons - Stacked vertically for better layout
                        VStack(spacing: 10) {
                            // Share and Navigate in a row
                            HStack(spacing: 10) {
                                Button(action: {
                                    shareLocation()
                                }) {
                                    HStack {
                                        Image(systemName: "square.and.arrow.up")
                                        Text("share".localized)
                                    }
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.blue)
                                    .cornerRadius(10)
                                }
                                
                                Button(action: {
                                    navigateToLocation()
                                }) {
                                    HStack {
                                        Image(systemName: "location.north.circle.fill")
                                        Text("navigate_to_location".localized)
                                    }
                                    .font(.headline)
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(Color.green)
                                    .cornerRadius(10)
                                }
                            }
                            
                            // Add to Folder Button - Full width
                            Button(action: {
                                showAddToFolder = true
                            }) {
                                HStack {
                                    Image(systemName: location.folder != nil ? "folder.fill" : "folder.badge.plus")
                                    Text(location.folder != nil ? "change_folder".localized : "add_to_folder".localized)
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.orange)
                                .cornerRadius(10)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .padding()
                }
                .frame(height: geometry.size.height * 0.4)
            }
            .navigationTitle("location_details".localized)
            .localized()
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                folderViewModel.authViewModel = authViewModel
                folderViewModel.loadFolders(context: modelContext)
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(activityItems: [locationCoordinatesString])
            }
            .sheet(isPresented: $showAddToFolder) {
                AddToFolderView(location: location)
            }
        }
    }
    
    // Share only coordinates (no personal data)
    private var locationCoordinatesString: String {
        String(format: "%.6f, %.6f", location.latitude, location.longitude)
    }
    
    private func shareLocation() {
        showShareSheet = true
    }
    
    private func navigateToLocation() {
        let mapItem = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        mapItem.name = location.name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
}


// Share Sheet wrapper for UIActivityViewController
struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        // No update needed
    }
}

#Preview {
    NavigationStack {
        MyLocationsView()
    }
    .modelContainer(for: LocationModel.self, inMemory: true)
}
