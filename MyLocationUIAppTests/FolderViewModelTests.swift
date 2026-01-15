//
//  FolderViewModelTests.swift
//  MyLocationUIAppTests
//
//  Created by Togrul Hashimov on 12.01.26.
//

import XCTest
import SwiftData
@testable import MyLocationUIApp

@MainActor
final class FolderViewModelTests: XCTestCase {
    
    var viewModel: FolderViewModel!
    var modelContainer: ModelContainer!
    var modelContext: ModelContext!
    
    override func setUp() async throws {
        try await super.setUp()
        
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        modelContainer = try ModelContainer(for: FolderModel.self, configurations: config)
        modelContext = ModelContext(modelContainer)
        
        viewModel = FolderViewModel()
    }
    
    override func tearDown() async throws {
        viewModel = nil
        modelContext = nil
        modelContainer = nil
        try await super.tearDown()
    }
    
    func testInitialState() {
        XCTAssertTrue(viewModel.folders.isEmpty)
        XCTAssertNil(viewModel.errorMessage)
    }
    
    func testCreateFolder() {
        let folderName = "Test Folder"
        
        viewModel.createFolder(name: folderName, context: modelContext)
        
        viewModel.loadFolders(context: modelContext)
        
        XCTAssertEqual(viewModel.folders.count, 1)
        XCTAssertEqual(viewModel.folders.first?.name, folderName)
    }
    
    func testCreateFolderWithAuthViewModel() {
        let folderName = "Test Folder"
        
        let authViewModel = AuthenticationViewModel()
        viewModel.authViewModel = authViewModel
        
        viewModel.createFolder(name: folderName, context: modelContext)
        
        viewModel.loadFolders(context: modelContext)
        
        XCTAssertEqual(viewModel.folders.count, 1)
        // Note: userId will be nil unless Firebase Auth is properly configured in tests
    }
    
    func testDeleteFolder() {
        let folder = FolderModel(name: "Test Folder")
        modelContext.insert(folder)
        try? modelContext.save()
        
        viewModel.loadFolders(context: modelContext)
        XCTAssertEqual(viewModel.folders.count, 1)
        
        viewModel.deleteFolder(folder, context: modelContext)
        
        viewModel.loadFolders(context: modelContext)
        XCTAssertTrue(viewModel.folders.isEmpty)
    }
    
    func testLoadFoldersFiltersByUserId() {
        let userId1 = "user-1"
        let userId2 = "user-2"
        
        let folder1 = FolderModel(name: "Folder 1", userId: userId1)
        let folder2 = FolderModel(name: "Folder 2", userId: userId2)
        let folder3 = FolderModel(name: "Folder 3", userId: nil)
        
        modelContext.insert(folder1)
        modelContext.insert(folder2)
        modelContext.insert(folder3)
        try? modelContext.save()
        
        // Set auth view model (userId will be computed from Firebase Auth)
        // For this test, we're testing that folders with userId are filtered
        let authViewModel = AuthenticationViewModel()
        viewModel.authViewModel = authViewModel
        
        viewModel.loadFolders(context: modelContext)
        
        // Since userId is nil (no Firebase Auth in tests), should only see folder3
        XCTAssertEqual(viewModel.folders.count, 1)
        XCTAssertNil(viewModel.folders.first?.userId)
    }
    
    func testAddLocationToFolder() {
        let folder = FolderModel(name: "Test Folder")
        let location = LocationModel(
            latitude: 40.7128,
            longitude: -74.0060,
            timestamp: Date(),
            name: "Test Location"
        )
        
        modelContext.insert(folder)
        modelContext.insert(location)
        try? modelContext.save()
        
        viewModel.addLocationToFolder(location, folder: folder, context: modelContext)
        
        // Reload to verify
        try? modelContext.save()
        let reloadedLocation = try? modelContext.fetch(FetchDescriptor<LocationModel>()).first
        XCTAssertEqual(reloadedLocation?.folder?.name, folder.name)
    }
    
    func testRemoveLocationFromFolder() {
        let folder = FolderModel(name: "Test Folder")
        let location = LocationModel(
            latitude: 40.7128,
            longitude: -74.0060,
            timestamp: Date(),
            name: "Test Location",
            folder: folder
        )
        
        modelContext.insert(folder)
        modelContext.insert(location)
        try? modelContext.save()
        
        viewModel.removeLocationFromFolder(location, context: modelContext)
        
        // Reload to verify
        try? modelContext.save()
        let reloadedLocation = try? modelContext.fetch(FetchDescriptor<LocationModel>()).first
        XCTAssertNil(reloadedLocation?.folder)
    }
}
