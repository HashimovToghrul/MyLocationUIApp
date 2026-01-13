//
//  LanguagePickerView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI

struct LanguagePickerView: View {
    @StateObject private var settingsViewModel = SettingsViewModel()
    @State private var showLanguageSelection = false
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    var body: some View {
        Button(action: {
            showLanguageSelection = true
        }) {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                    .font(.system(size: 16))
                Text(settingsViewModel.selectedLanguage.flag)
                    .font(.system(size: 16))
            }
            .foregroundColor(.blue)
            .padding(8)
            .background(Color.blue.opacity(0.1))
            .cornerRadius(8)
        }
        .sheet(isPresented: $showLanguageSelection) {
            LanguageSelectionView(settingsViewModel: settingsViewModel)
        }
    }
}


#Preview {
    LanguagePickerView()
}
