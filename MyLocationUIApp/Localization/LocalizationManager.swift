//
//  LocalizationManager.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import SwiftUI
import Combine

class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()
    
    @Published var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "appLanguage")
            NotificationCenter.default.post(name: .languageChanged, object: nil)
        }
    }
    
    private init() {
        if let savedLanguage = UserDefaults.standard.string(forKey: "appLanguage"),
           let language = AppLanguage(rawValue: savedLanguage) {
            self.currentLanguage = language
        } else {
            self.currentLanguage = .english
        }
    }
    
    func localize(_ key: String) -> String {
        let path = Bundle.main.path(forResource: currentLanguage.rawValue, ofType: "lproj")
        let bundle = path != nil ? Bundle(path: path!) : Bundle.main
        
        return bundle?.localizedString(forKey: key, value: nil, table: nil) ?? key
    }
}

extension Notification.Name {
    static let languageChanged = Notification.Name("languageChanged")
    static let networkConnected = Notification.Name("networkConnected")
    static let userDidSignOut = Notification.Name("userDidSignOut")
    static let requestSignIn = Notification.Name("requestSignIn")
    static let userDidSignIn = Notification.Name("userDidSignIn")
}

// Extension to provide localized strings
extension String {
    var localized: String {
        return LocalizationManager.shared.localize(self)
    }
}

// View modifier to observe language changes
struct LocalizedView: ViewModifier {
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    func body(content: Content) -> some View {
        content
            .id(localizationManager.currentLanguage)
    }
}

extension View {
    func localized() -> some View {
        modifier(LocalizedView())
    }
}
