//
//  FolderModel.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import SwiftData
import CoreLocation

@Model
final class FolderModel {
    var name: String
    var timestamp: Date
    var userId: String? // Track which user owns this folder (nil for local-only folders)
    var firebaseId: String?
    var needsSync: Bool = false
    
    @Relationship(deleteRule: .nullify, inverse: \LocationModel.folder)
    var locations: [LocationModel]?
    
    init(name: String, timestamp: Date = Date(), userId: String? = nil, firebaseId: String? = nil, needsSync: Bool = false) {
        self.name = name
        self.timestamp = timestamp
        self.userId = userId
        self.firebaseId = firebaseId
        self.needsSync = needsSync
    }
}
