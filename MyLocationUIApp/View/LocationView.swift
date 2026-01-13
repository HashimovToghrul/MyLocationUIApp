//
//  LocationView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//
//  This file is kept for backward compatibility but is no longer used.
//  The app now uses ContentView with MyLocationsView and AddLocationView.
//

import SwiftUI
import SwiftData
import MapKit

// This view is deprecated - using ContentView with MyLocationsView and AddLocationView instead
struct LocationView: View {
    var body: some View {
        ContentView()
    }
}

#Preview {
    LocationView()
        .modelContainer(for: LocationModel.self, inMemory: true)
}
