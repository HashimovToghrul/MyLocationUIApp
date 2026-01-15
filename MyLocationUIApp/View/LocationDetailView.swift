//
//  LocationDetailView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData
import MapKit
import UIKit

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
                                // Preload folders before showing sheet
                                folderViewModel.authViewModel = authViewModel
                                folderViewModel.loadFolders(context: modelContext)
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
            AddToFolderView(location: location, folderViewModel: folderViewModel)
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
