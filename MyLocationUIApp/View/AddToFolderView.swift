//
//  AddToFolderView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct AddToFolderView: View {
    let location: LocationModel
    @ObservedObject var folderViewModel: FolderViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    init(location: LocationModel, folderViewModel: FolderViewModel) {
        self.location = location
        self._folderViewModel = ObservedObject(wrappedValue: folderViewModel)
    }
    
    var body: some View {
        NavigationStack {
            List {
                // Remove from folder option
                if location.folder != nil {
                    Button(action: {
                        folderViewModel.removeLocationFromFolder(location, context: modelContext)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "folder.badge.minus")
                                .foregroundColor(.red)
                            Text("remove_from_folder".localized)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                // Folder list
                if folderViewModel.folders.isEmpty {
                    Text("no_folders".localized)
                        .foregroundColor(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(folderViewModel.folders) { folder in
                        Button(action: {
                            folderViewModel.addLocationToFolder(location, folder: folder, context: modelContext)
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: "folder.fill")
                                    .foregroundColor(folder == location.folder ? .blue : .gray)
                                Text(folder.name)
                                Spacer()
                                if folder == location.folder {
                                    Image(systemName: "checkmark")
                                        .foregroundColor(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("add_to_folder".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done".localized) {
                        dismiss()
                    }
                }
            }
        }
        .localized()
    }
}

#Preview {
    AddToFolderView(location: LocationModel(latitude: 40.7128, longitude: -74.0060, timestamp: Date(), name: "Test"), folderViewModel: FolderViewModel())
        .modelContainer(for: [LocationModel.self, FolderModel.self], inMemory: true)
}
