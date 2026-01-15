//
//  FoldersView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct FoldersView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var folderViewModel = FolderViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    @State private var showDeleteAlert = false
    @State private var folderToDelete: FolderModel?
    
    // Use folders from viewModel which are already filtered
    private var folders: [FolderModel] {
        folderViewModel.folders
    }
    
    var body: some View {
        NavigationStack {
            Group {
                if folders.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "folder")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("no_folders".localized)
                            .font(.title2)
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(folders) { folder in
                            NavigationLink(destination: FolderLocationsView(folder: folder)) {
                                HStack {
                                    Image(systemName: "folder.fill")
                                        .foregroundColor(.blue)
                                        .font(.title2)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(folder.name)
                                            .font(.headline)
                                        Text("\(folder.locations?.count ?? 0) locations")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .onDelete { indexSet in
                            for index in indexSet {
                                folderToDelete = folders[index]
                                showDeleteAlert = true
                            }
                        }
                    }
                }
            }
            .navigationTitle("folders".localized)
            .localized()
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: CreateFolderView()) {
                        Image(systemName: "folder.badge.plus")
                            .foregroundColor(.blue)
                    }
                }
            }
            .onAppear {
                folderViewModel.authViewModel = authViewModel
                folderViewModel.loadFolders(context: modelContext)
            }
            .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
                folderViewModel.loadFolders(context: modelContext)
                
                // If user just signed in, sync local folders to Firebase
                if newValue && !oldValue {
                    Task {
                        await FirebaseSyncService.shared.syncLocalDataToFirebase(context: modelContext)
                    }
                }
            }
            .alert("delete_folder".localized, isPresented: $showDeleteAlert) {
                Button("cancel".localized, role: .cancel) {
                    folderToDelete = nil
                }
                Button("delete_folder".localized, role: .destructive) {
                    if let folder = folderToDelete {
                        folderViewModel.deleteFolder(folder, context: modelContext)
                    }
                    folderToDelete = nil
                }
            } message: {
                Text("delete_folder_confirm".localized)
            }
        }
    }
}

struct FolderLocationsView: View {
    let folder: FolderModel
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var folderViewModel = FolderViewModel()
    @State private var showAddLocation = false
    @Query private var allLocations: [LocationModel]
    
    // Filter locations by folder
    private var folderLocations: [LocationModel] {
        allLocations.filter { $0.folder?.persistentModelID == folder.persistentModelID }
    }
    
    var body: some View {
        Group {
            if folderLocations.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "mappin.slash")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    Text("no_locations_saved".localized)
                        .font(.title2)
                        .fontWeight(.semibold)
                    Text("tap_add_to_add_locations".localized)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(folderLocations) { location in
                        NavigationLink(destination: LocationDetailView(location: location)) {
                            LocationRowView(location: location)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                folderViewModel.removeLocationFromFolder(location, context: modelContext)
                            } label: {
                                Label("remove_from_folder".localized, systemImage: "folder.badge.minus")
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(folder.name)
        .localized()
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showAddLocation = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(.blue)
                }
            }
        }
        .sheet(isPresented: $showAddLocation) {
            AddLocationToFolderView(folder: folder)
        }
        .onAppear {
            folderViewModel.authViewModel = authViewModel
        }
    }
}

#Preview {
    NavigationStack {
        FoldersView()
    }
    .modelContainer(for: [LocationModel.self, FolderModel.self], inMemory: true)
}
