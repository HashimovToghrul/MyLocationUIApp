//
//  FirestoreFolder.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import FirebaseFirestore

struct FirestoreFolder: Codable {
    @DocumentID var id: String?
    var name: String
    var timestamp: Date
    var synced: Bool = true
    
    init(id: String? = nil, name: String, timestamp: Date, synced: Bool = true) {
        self.id = id
        self.name = name
        self.timestamp = timestamp
        self.synced = synced
    }
    
    // Convert from FolderModel
    init(from folder: FolderModel) {
        self.id = folder.firebaseId
        self.name = folder.name
        self.timestamp = folder.timestamp
        self.synced = !folder.needsSync
    }
}
