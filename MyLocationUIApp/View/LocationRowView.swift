//
//  LocationRowView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct LocationRowView: View {
    let location: LocationModel
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(location.name)
                    .font(.headline)
                    .foregroundColor(Color(white: 0.1))
                
                Text(location.timestamp, format: .dateTime)
                    .font(.caption)
                    .foregroundColor(Color(white: 0.35))
                
                if let folder = location.folder {
                    HStack(spacing: 4) {
                        Image(systemName: "folder.fill")
                            .font(.caption2)
                            .foregroundColor(Color(red: 0.0, green: 0.3, blue: 0.7))
                        Text(folder.name)
                            .font(.caption2)
                            .foregroundColor(Color(red: 0.0, green: 0.3, blue: 0.7))
                    }
                    .padding(.top, 2)
                }
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
    }
}
