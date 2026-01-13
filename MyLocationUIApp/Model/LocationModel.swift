//
//  LocationModel.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class LocationModel {
    var latitude: Double
    var longitude: Double
    var timestamp: Date
    var name: String
    var needsSync: Bool = false
    var firebaseId: String?
    var userId: String? // Track which user owns this location (nil for local-only locations)
    var folder: FolderModel? // Optional folder assignment
    
    init(latitude: Double, longitude: Double, timestamp: Date, name: String, needsSync: Bool = false, firebaseId: String? = nil, userId: String? = nil, folder: FolderModel? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.name = name
        self.needsSync = needsSync
        self.firebaseId = firebaseId
        self.userId = userId
        self.folder = folder
    }
    
    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }
}
