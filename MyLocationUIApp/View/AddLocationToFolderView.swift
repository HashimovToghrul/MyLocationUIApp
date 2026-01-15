//
//  AddLocationToFolderView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct AddLocationToFolderView: View {
    let folder: FolderModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var locationViewModel = LocationViewModel()
    @StateObject private var folderViewModel = FolderViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    @State private var isSelectionMode = false
    @State private var selectedLocationIDs: Set<PersistentIdentifier> = []
    
    // Get all locations that are not in this folder
    @Query private var allLocations: [LocationModel]
    
    private var availableLocations: [LocationModel] {
        let currentUserId = authViewModel.userId
        let filteredLocations: [LocationModel]
        
        if let userId = currentUserId {
            // User is logged in: ONLY show their locations (strict isolation)
            filteredLocations = allLocations.filter { $0.userId == userId }
        } else {
            // User is not logged in: only show local-only locations (no userId)
            filteredLocations = allLocations.filter { $0.userId == nil }
        }
        
        // Filter out locations already in this folder
        return filteredLocations.filter { location in
            location.folder?.persistentModelID != folder.persistentModelID
        }
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if availableLocations.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "mappin.slash")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("no_locations_available".localized)
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("all_locations_in_folder".localized)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(availableLocations) { location in
                            if isSelectionMode {
                                HStack {
                                    Button(action: {
                                        let locationID = location.persistentModelID
                                        if selectedLocationIDs.contains(locationID) {
                                            selectedLocationIDs.remove(locationID)
                                        } else {
                                            selectedLocationIDs.insert(locationID)
                                        }
                                    }) {
                                        Image(systemName: selectedLocationIDs.contains(location.persistentModelID) ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(selectedLocationIDs.contains(location.persistentModelID) ? .blue : .gray)
                                            .font(.title3)
                                    }
                                    .buttonStyle(.plain)
                                    
                                    LocationRowView(location: location)
                                }
                            } else {
                                Button(action: {
                                    folderViewModel.addLocationToFolder(location, folder: folder, context: modelContext)
                                    dismiss()
                                }) {
                                    LocationRowView(location: location)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("add_locations_to_folder".localized)
            .localized()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if isSelectionMode {
                        Button("cancel".localized) {
                            isSelectionMode = false
                            selectedLocationIDs.removeAll()
                        }
                    } else {
                        Button("done".localized) {
                            dismiss()
                        }
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if isSelectionMode {
                        Button("add_selected".localized) {
                            addSelectedLocations()
                        }
                        .disabled(selectedLocationIDs.isEmpty)
                    } else {
                        Button("select".localized) {
                            isSelectionMode = true
                        }
                    }
                }
            }
        }
        .onAppear {
            locationViewModel.authViewModel = authViewModel
            folderViewModel.authViewModel = authViewModel
            locationViewModel.loadSavedLocations(context: modelContext)
        }
    }
    
    private func addSelectedLocations() {
        let selectedLocations = availableLocations.filter { location in
            selectedLocationIDs.contains(location.persistentModelID)
        }
        
        for location in selectedLocations {
            folderViewModel.addLocationToFolder(location, folder: folder, context: modelContext)
        }
        dismiss()
    }
}

#Preview {
    AddLocationToFolderView(folder: FolderModel(name: "Test Folder"))
        .modelContainer(for: [LocationModel.self, FolderModel.self], inMemory: true)
}
