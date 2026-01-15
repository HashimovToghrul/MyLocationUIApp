//
//  FolderModelTests.swift
//  MyLocationUIAppTests
//
//  Created by Togrul Hashimov on 12.01.26.
//

import XCTest
@testable import MyLocationUIApp

final class FolderModelTests: XCTestCase {
    
    func testFolderModelInitialization() {
        let name = "Test Folder"
        let timestamp = Date()
        
        let folder = FolderModel(name: name, timestamp: timestamp)
        
        XCTAssertEqual(folder.name, name)
        XCTAssertEqual(folder.timestamp, timestamp)
        XCTAssertNil(folder.userId)
        XCTAssertNil(folder.firebaseId)
        XCTAssertFalse(folder.needsSync)
    }
    
    func testFolderModelWithAllParameters() {
        let name = "Test Folder"
        let timestamp = Date()
        let userId = "test-user-id"
        let firebaseId = "test-firebase-id"
        
        let folder = FolderModel(
            name: name,
            timestamp: timestamp,
            userId: userId,
            firebaseId: firebaseId,
            needsSync: true
        )
        
        XCTAssertEqual(folder.name, name)
        XCTAssertEqual(folder.timestamp, timestamp)
        XCTAssertEqual(folder.userId, userId)
        XCTAssertEqual(folder.firebaseId, firebaseId)
        XCTAssertTrue(folder.needsSync)
    }
    
    func testFolderModelDefaultTimestamp() {
        let name = "Test Folder"
        let beforeCreation = Date()
        
        let folder = FolderModel(name: name)
        
        let afterCreation = Date()
        XCTAssertGreaterThanOrEqual(folder.timestamp, beforeCreation)
        XCTAssertLessThanOrEqual(folder.timestamp, afterCreation)
    }
}
