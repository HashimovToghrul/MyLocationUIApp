//
//  FirestoreLocation.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import FirebaseFirestore

struct FirestoreLocation: Codable {
    @DocumentID var id: String?
    var latitude: Double
    var longitude: Double
    var timestamp: Date
    var name: String
    var synced: Bool = true
    var folderId: String? // Optional folder reference
    
    init(id: String? = nil, latitude: Double, longitude: Double, timestamp: Date, name: String, synced: Bool = true, folderId: String? = nil) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.name = name
        self.synced = synced
        self.folderId = folderId
    }
    
    // Convert from LocationModel
    init(from location: LocationModel) {
        self.id = location.firebaseId
        self.latitude = location.latitude
        self.longitude = location.longitude
        self.timestamp = location.timestamp
        self.name = location.name
        self.synced = !location.needsSync
        self.folderId = location.folder?.firebaseId
    }
    
    // Convert to LocationModel data (for creating new LocationModel)
    func toLocationModelData() -> (latitude: Double, longitude: Double, timestamp: Date, name: String) {
        return (latitude: latitude, longitude: longitude, timestamp: timestamp, name: name)
    }
}
