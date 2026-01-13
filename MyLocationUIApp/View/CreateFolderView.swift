//
//  CreateFolderView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct CreateFolderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @StateObject private var folderViewModel = FolderViewModel()
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    @State private var folderName: String = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("enter_folder_name".localized, text: $folderName)
                } header: {
                    Text("folder_name".localized)
                }
            }
            .navigationTitle("create_folder".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("cancel".localized) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("create_folder".localized) {
                        createFolder()
                    }
                    .disabled(folderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .onAppear {
            folderViewModel.authViewModel = authViewModel
        }
        .localized()
    }
    
    private func createFolder() {
        let trimmedName = folderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        folderViewModel.createFolder(name: trimmedName, context: modelContext)
        dismiss()
    }
}

#Preview {
    CreateFolderView()
        .modelContainer(for: [LocationModel.self, FolderModel.self], inMemory: true)
}
