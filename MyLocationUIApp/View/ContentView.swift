//
//  ContentView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @ObservedObject private var localizationManager = LocalizationManager.shared
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                NavigationLink(destination: MyLocationsView()) {
                    Label("my_locations".localized, systemImage: "list.bullet")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.blue)
                        .cornerRadius(12)
                }
                
                NavigationLink(destination: FoldersView()) {
                    Label("folders".localized, systemImage: "folder.fill")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.orange)
                        .cornerRadius(12)
                }
                
                NavigationLink(destination: AddLocationView()) {
                    Label("add_location".localized, systemImage: "plus.circle.fill")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.green)
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .navigationTitle("location_app".localized)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .localized()
        .onReceive(NotificationCenter.default.publisher(for: .userDidSignIn)) { _ in
            // Sync local data to Firebase when user signs in (from any screen)
            Task {
                // First, sync all local-only data (userId = nil) to Firebase
                await FirebaseSyncService.shared.syncLocalDataToFirebase(context: modelContext)
                
                // Then, sync from Firebase to get any cloud data
                do {
                    try await FirebaseSyncService.shared.syncFromFirebase(context: modelContext)
                } catch {
                    print("Failed to sync from Firebase after sign in: \(error.localizedDescription)")
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [LocationModel.self, FolderModel.self], inMemory: true)
}
