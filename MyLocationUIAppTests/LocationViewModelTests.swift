//
//  LocationViewModelTests.swift
//  MyLocationUIAppTests
//
//  Created by Togrul Hashimov on 12.01.26.
//

import XCTest
import CoreLocation
import SwiftData
@testable import MyLocationUIApp

@MainActor
final class LocationViewModelTests: XCTestCase {
    
    var viewModel: LocationViewModel!
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    
    override func setUp() async throws {
        try await super.setUp()
        
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: LocationModel.self, configurations: config)
        modelContext = ModelContext(modelContainer)
        
        viewModel = LocationViewModel()
    }
    
    override func tearDown() async throws {
        viewModel = nil
        modelContext = nil
        modelContainer = nil
        try await super.tearDown()
    }
    
    func testInitialState() {
        XCTAssertNil(viewModel.currentLocation)
        XCTAssertEqual(viewModel.locationName, "Unknown")
        XCTAssertEqual(viewModel.authorizationStatus, .notDetermined)
        XCTAssertFalse(viewModel.isTracking)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.savedLocations.isEmpty)
    }
    
    func testSaveLocation() {
        let latitude = 40.7128
        let longitude = -74.0060
        let name = "Test Location"
        
        viewModel.saveLocation(
            latitude: latitude,
            longitude: longitude,
            title: name,
            context: modelContext
        )
        
        viewModel.loadSavedLocations(context: modelContext)
        
        XCTAssertEqual(viewModel.savedLocations.count, 1)
        XCTAssertEqual(viewModel.savedLocations.first?.latitude, latitude)
        XCTAssertEqual(viewModel.savedLocations.first?.longitude, longitude)
        XCTAssertEqual(viewModel.savedLocations.first?.name, name)
    }
    
    func testSaveLocationWithAuthViewModel() {
        let latitude = 40.7128
        let longitude = -74.0060
        let name = "Test Location"
        
        // Create an auth view model (userId will be nil unless Firebase is configured)
        let authViewModel = AuthenticationViewModel()
        viewModel.authViewModel = authViewModel
        
        viewModel.saveLocation(
            latitude: latitude,
            longitude: longitude,
            title: name,
            context: modelContext
        )
        
        viewModel.loadSavedLocations(context: modelContext)
        
        XCTAssertEqual(viewModel.savedLocations.count, 1)
        // Note: userId will be nil unless Firebase Auth is properly configured in tests
    }
    
    func testDeleteLocation() {
        // Create and save a location
        let location = LocationModel(
            latitude: 40.7128,
            longitude: -74.0060,
            timestamp: Date(),
            name: "Test Location"
        )
        modelContext.insert(location)
        try? modelContext.save()
        
        viewModel.loadSavedLocations(context: modelContext)
        XCTAssertEqual(viewModel.savedLocations.count, 1)
        
        // Delete the location
        viewModel.deleteLocation(location, context: modelContext)
        
        viewModel.loadSavedLocations(context: modelContext)
        XCTAssertTrue(viewModel.savedLocations.isEmpty)
    }
    
    func testLoadSavedLocationsFiltersByUserId() {
        let userId1 = "user-1"
        let userId2 = "user-2"
        
        // Create locations for different users
        let location1 = LocationModel(
            latitude: 40.7128,
            longitude: -74.0060,
            timestamp: Date(),
            name: "Location 1",
            userId: userId1
        )
        
        let location2 = LocationModel(
            latitude: 41.8781,
            longitude: -87.6298,
            timestamp: Date(),
            name: "Location 2",
            userId: userId2
        )
        
        let location3 = LocationModel(
            latitude: 34.0522,
            longitude: -118.2437,
            timestamp: Date(),
            name: "Location 3",
            userId: nil
        )
        
        modelContext.insert(location1)
        modelContext.insert(location2)
        modelContext.insert(location3)
        try? modelContext.save()
        
        // Set auth view model (userId will be computed from Firebase Auth)
        // For this test, we're testing that locations with userId are filtered
        // Note: In a real scenario, userId comes from Firebase Auth.currentUser?.uid
        let authViewModel = AuthenticationViewModel()
        viewModel.authViewModel = authViewModel
        
        viewModel.loadSavedLocations(context: modelContext)
        
        // Since userId is nil (no Firebase Auth in tests), should only see location3
        XCTAssertEqual(viewModel.savedLocations.count, 1)
        XCTAssertNil(viewModel.savedLocations.first?.userId)
    }
    
    func testLoadSavedLocationsForAnonymousUser() {
        // Create locations
        let location1 = LocationModel(
            latitude: 40.7128,
            longitude: -74.0060,
            timestamp: Date(),
            name: "Location 1",
            userId: "user-1"
        )
        
        let location2 = LocationModel(
            latitude: 41.8781,
            longitude: -87.6298,
            timestamp: Date(),
            name: "Location 2",
            userId: nil
        )
        
        modelContext.insert(location1)
        modelContext.insert(location2)
        try? modelContext.save()
        
        // No auth view model (anonymous user)
        viewModel.authViewModel = nil
        
        viewModel.loadSavedLocations(context: modelContext)
        
        // Should only see location2 (no userId)
        XCTAssertEqual(viewModel.savedLocations.count, 1)
        XCTAssertNil(viewModel.savedLocations.first?.userId)
    }
}
