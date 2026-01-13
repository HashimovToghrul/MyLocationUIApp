//
//  LocationViewModel.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import CoreLocation
import MapKit
import SwiftData
import Combine

@MainActor
class LocationViewModel: ObservableObject {
    @Published var currentLocation: CLLocation?
    @Published var locationName: String = "Unknown"
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isTracking: Bool = false
    @Published var errorMessage: String?
    @Published var savedLocations: [LocationModel] = []
    
    private let locationService: LocationService
    private let syncService = FirebaseSyncService.shared
    private let networkMonitor = NetworkMonitor.shared
    var authViewModel: AuthenticationViewModel?
    private var cancellables = Set<AnyCancellable>()
    // Using MKReverseGeocodingRequest for reverse geocoding (MapKit API)
    // This replaces the deprecated CLGeocoder.reverseGeocodeLocation in iOS 26.0
    
    init(locationService: LocationService = LocationService(), authViewModel: AuthenticationViewModel? = nil) {
        self.locationService = locationService
        self.authViewModel = authViewModel
        
        // Subscribe to location service updates
        locationService.$currentLocation
            .assign(to: \.currentLocation, on: self)
            .store(in: &cancellables)
        
        locationService.$authorizationStatus
            .assign(to: \.authorizationStatus, on: self)
            .store(in: &cancellables)
        
        locationService.$errorMessage
            .assign(to: \.errorMessage, on: self)
            .store(in: &cancellables)
        
        // Update location name when location changes
        $currentLocation
            .compactMap { $0 }
            .sink { [weak self] location in
                self?.reverseGeocode(location: location)
            }
            .store(in: &cancellables)
    }
    
    func requestLocationPermission() {
        locationService.requestPermission()
    }
    
    func startTracking() {
        locationService.startLocationUpdates()
        isTracking = true
    }
    
    func stopTracking() {
        locationService.stopLocationUpdates()
        isTracking = false
    }
    
    func saveCurrentLocation(context: ModelContext) {
        guard let location = currentLocation else {
            errorMessage = "No location available to save"
            return
        }
        
        let isUserSignedIn = authViewModel?.isUserSignedIn ?? false
        let userId = isUserSignedIn ? authViewModel?.userId : nil
        
        let locationModel = LocationModel(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            timestamp: Date(),
            name: locationName,
            needsSync: false,
            firebaseId: nil,
            userId: userId
        )
        
        context.insert(locationModel)
        
        do {
            try context.save()
            loadSavedLocations(context: context)
            
            // Save to Firebase if user is signed in and online
            if isUserSignedIn, let userId = userId {
                if NetworkMonitor.shared.isConnected {
                    Task {
                        do {
                            try await syncService.saveLocationToFirebase(locationModel, userId: userId)
                            locationModel.needsSync = false
                            try context.save()
                        } catch {
                            locationModel.needsSync = true
                            try context.save()
                        }
                    }
                } else {
                    locationModel.needsSync = true
                    try context.save()
                }
            }
        } catch {
            errorMessage = "Failed to save location: \(error.localizedDescription)"
        }
    }
    
    func saveLocation(latitude: Double, longitude: Double, title: String, context: ModelContext) {
        let isUserSignedIn = authViewModel?.isUserSignedIn ?? false
        let needsSync = isUserSignedIn && NetworkMonitor.shared.isConnected
        let userId = isUserSignedIn ? authViewModel?.userId : nil
        
        let locationModel = LocationModel(
            latitude: latitude,
            longitude: longitude,
            timestamp: Date(),
            name: title,
            needsSync: needsSync,
            firebaseId: nil,
            userId: userId
        )
        
        context.insert(locationModel)
        
        do {
            try context.save()
            loadSavedLocations(context: context)
            
            // Save to Firebase if user is signed in and online
            if isUserSignedIn, let userId = userId {
                if NetworkMonitor.shared.isConnected {
                    Task {
                        do {
                            try await syncService.saveLocationToFirebase(locationModel, userId: userId)
                            // Mark as synced
                            locationModel.needsSync = false
                            try context.save()
                        } catch {
                            // Mark as needing sync for later
                            locationModel.needsSync = true
                            try context.save()
                        }
                    }
                } else {
                    // Mark as needing sync when connection is restored
                    locationModel.needsSync = true
                    try context.save()
                }
            }
        } catch {
            errorMessage = "Failed to save location: \(error.localizedDescription)"
        }
    }
    
    func loadSavedLocations(context: ModelContext) {
        // Filter locations by current user ID if logged in
        let currentUserId = authViewModel?.userId
        
        let descriptor: FetchDescriptor<LocationModel>
        if let userId = currentUserId {
            // User is logged in: only show their locations
            descriptor = FetchDescriptor<LocationModel>(
                predicate: #Predicate<LocationModel> { $0.userId == userId || $0.userId == nil },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        } else {
            // User is not logged in: only show local-only locations (no userId)
            descriptor = FetchDescriptor<LocationModel>(
                predicate: #Predicate<LocationModel> { $0.userId == nil },
                sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
            )
        }
        
        do {
            savedLocations = try context.fetch(descriptor)
        } catch {
            errorMessage = "Failed to load locations: \(error.localizedDescription)"
        }
    }
    
    func deleteLocation(_ location: LocationModel, context: ModelContext) {
        context.delete(location)
        
        do {
            try context.save()
            loadSavedLocations(context: context)
        } catch {
            errorMessage = "Failed to delete location: \(error.localizedDescription)"
        }
    }
    
    private func reverseGeocode(location: CLLocation) {
        // Use MKReverseGeocodingRequest (MapKit API) - replaces deprecated CLGeocoder in iOS 26.0
        guard let request = MKReverseGeocodingRequest(location: location) else {
                   locationName = "Unknown"
                   return
               }
        
        request.getMapItems { [weak self] mapItems, error in
            guard let self = self else { return }
            
            if let error = error {
                self.locationName = "Unknown"
                return
            }
            
            if let mapItem = mapItems?.first {
                self.locationName = self.formatAddress(from: mapItem)
            } else {
                self.locationName = "Unknown"
            }
        }
    }
    
    func reverseGeocodeLocation(_ location: CLLocation, completion: @escaping (String) -> Void) {
        // Use MKReverseGeocodingRequest (MapKit API) - replaces deprecated CLGeocoder in iOS 26.0
        guard let request = MKReverseGeocodingRequest(location: location) else {
            completion("Unknown")
            return
        }
        
        request.getMapItems { mapItems, error in
            if let error = error {
                completion("Unknown")
                return
            }
            
            if let mapItem = mapItems?.first {
                let address = self.formatAddress(from: mapItem)
                completion(address)
            } else {
                completion("Unknown")
            }
        }
    }
    
    /// Formats an MKMapItem into a readable address string
    /// Uses MKMapItem's name and placemark properties
    private func formatAddress(from mapItem: MKMapItem) -> String {
        // First, try to use MKMapItem's name property
        if let name = mapItem.name, !name.isEmpty {
            return name
        }
        
        // Fallback: Use placemark to construct address (deprecated but still functional)
        let placemark = mapItem.placemark
        var components: [String] = []
        
        // Street address
        if let thoroughfare = placemark.thoroughfare {
            var street = thoroughfare
            if let subThoroughfare = placemark.subThoroughfare {
                street = "\(subThoroughfare) \(thoroughfare)"
            }
            components.append(street)
        }
        
        // City/Locality
        if let locality = placemark.locality {
            components.append(locality)
        }
        
        // State/Administrative Area
        if let administrativeArea = placemark.administrativeArea {
            components.append(administrativeArea)
        }
        
        // Country
        if let country = placemark.country {
            components.append(country)
        }
        
        if !components.isEmpty {
            return components.joined(separator: ", ")
        }
        
        // Final fallback
        return "Unknown Location"
    }
    
    var locationString: String {
        guard let location = currentLocation else {
            return "No location available"
        }
        return String(format: "%.6f, %.6f", 
                     location.coordinate.latitude, 
                     location.coordinate.longitude)
    }
    
    var formattedTimestamp: String {
        guard let location = currentLocation else {
            return ""
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter.string(from: Date())
    }
}
