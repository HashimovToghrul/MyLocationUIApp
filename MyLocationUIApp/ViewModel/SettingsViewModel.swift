//
//  SettingsViewModel.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import SwiftUI
import CoreLocation
import Combine

enum AppLanguage: String, CaseIterable {
    case english = "en"
    case russian = "ru"
    case turkish = "tr"
    
    var displayName: String {
        switch self {
        case .english:
            return "English"
        case .russian:
            return "Русский"
        case .turkish:
            return "Türkçe"
        }
    }
    
    var flag: String {
        switch self {
        case .english:
            return "🇬🇧"
        case .russian:
            return "🇷🇺"
        case .turkish:
            return "🇹🇷"
        }
    }
}

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var selectedLanguage: AppLanguage {
        didSet {
            // Defer the update to avoid publishing during view updates
            Task { @MainActor in
                LocalizationManager.shared.currentLanguage = selectedLanguage
            }
        }
    }
    
    @Published var locationPermissionStatus: CLAuthorizationStatus = .notDetermined
    
    init() {
        // Load saved language preference
        if let savedLanguage = UserDefaults.standard.string(forKey: "appLanguage"),
           let language = AppLanguage(rawValue: savedLanguage) {
            self.selectedLanguage = language
            // Defer the update to avoid publishing during initialization
            Task { @MainActor in
                LocalizationManager.shared.currentLanguage = language
            }
        } else {
            self.selectedLanguage = .english
            // Defer the update to avoid publishing during initialization
            Task { @MainActor in
                LocalizationManager.shared.currentLanguage = .english
            }
        }
    }
    
    func updateLocationPermissionStatus(_ status: CLAuthorizationStatus) {
        locationPermissionStatus = status
    }
    
    var locationPermissionStatusString: String {
        switch locationPermissionStatus {
        case .notDetermined:
            return "not_determined".localized
        case .restricted:
            return "restricted".localized
        case .denied:
            return "denied".localized
        case .authorizedWhenInUse:
            return "authorized_when_in_use".localized
        case .authorizedAlways:
            return "authorized_always".localized
        @unknown default:
            return "unknown".localized
        }
    }
    
    var locationPermissionStatusColor: Color {
        switch locationPermissionStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            return .green
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .orange
        @unknown default:
            return .gray
        }
    }
    
    func logout() {
        // Clear user data if needed
        UserDefaults.standard.removeObject(forKey: "appLanguage")
        // You can add more logout logic here
    }
}
