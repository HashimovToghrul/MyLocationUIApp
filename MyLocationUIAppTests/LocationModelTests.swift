//
//  LocationModelTests.swift
//  MyLocationUIAppTests
//
//  Created by Togrul Hashimov on 12.01.26.
//

import XCTest
import CoreLocation
@testable import MyLocationUIApp

final class LocationModelTests: XCTestCase {
    
    func testLocationModelInitialization() {
        let latitude = 40.7128
        let longitude = -74.0060
        let timestamp = Date()
        let name = "Test Location"
        
        let location = LocationModel(
            latitude: latitude,
            longitude: longitude,
            timestamp: timestamp,
            name: name
        )
        
        XCTAssertEqual(location.latitude, latitude)
        XCTAssertEqual(location.longitude, longitude)
        XCTAssertEqual(location.timestamp, timestamp)
        XCTAssertEqual(location.name, name)
        XCTAssertFalse(location.needsSync)
        XCTAssertNil(location.firebaseId)
        XCTAssertNil(location.userId)
        XCTAssertNil(location.folder)
    }
    
    func testLocationModelWithAllParameters() {
        let latitude = 40.7128
        let longitude = -74.0060
        let timestamp = Date()
        let name = "Test Location"
        let firebaseId = "test-firebase-id"
        let userId = "test-user-id"
        
        let location = LocationModel(
            latitude: latitude,
            longitude: longitude,
            timestamp: timestamp,
            name: name,
            needsSync: true,
            firebaseId: firebaseId,
            userId: userId
        )
        
        XCTAssertEqual(location.latitude, latitude)
        XCTAssertEqual(location.longitude, longitude)
        XCTAssertEqual(location.name, name)
        XCTAssertTrue(location.needsSync)
        XCTAssertEqual(location.firebaseId, firebaseId)
        XCTAssertEqual(location.userId, userId)
    }
    
    func testLocationModelCoordinate() {
        let latitude = 40.7128
        let longitude = -74.0060
        let location = LocationModel(
            latitude: latitude,
            longitude: longitude,
            timestamp: Date(),
            name: "Test"
        )
        
        let coordinate = location.coordinate
        XCTAssertEqual(coordinate.latitude, latitude, accuracy: 0.0001)
        XCTAssertEqual(coordinate.longitude, longitude, accuracy: 0.0001)
    }
    
    func testLocationModelLocation() {
        let latitude = 40.7128
        let longitude = -74.0060
        let location = LocationModel(
            latitude: latitude,
            longitude: longitude,
            timestamp: Date(),
            name: "Test"
        )
        
        let clLocation = location.location
        XCTAssertEqual(clLocation.coordinate.latitude, latitude, accuracy: 0.0001)
        XCTAssertEqual(clLocation.coordinate.longitude, longitude, accuracy: 0.0001)
    }
}
