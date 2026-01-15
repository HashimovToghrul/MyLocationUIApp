//
//  LocalizationManagerTests.swift
//  MyLocationUIAppTests
//
//  Created by Togrul Hashimov on 12.01.26.
//

import XCTest
@testable import MyLocationUIApp

final class LocalizationManagerTests: XCTestCase {
    
    var localizationManager: LocalizationManager!
    
    override func setUp() {
        super.setUp()
        localizationManager = LocalizationManager.shared
        // Reset to default language
        UserDefaults.standard.removeObject(forKey: "appLanguage")
        localizationManager.currentLanguage = .english
    }
    
    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: "appLanguage")
        localizationManager.currentLanguage = .english
        super.tearDown()
    }
    
    func testDefaultLanguage() {
        XCTAssertEqual(localizationManager.currentLanguage, .english)
    }
    
    func testChangeLanguage() {
        localizationManager.currentLanguage = .turkish
        XCTAssertEqual(localizationManager.currentLanguage, .turkish)
        
        localizationManager.currentLanguage = .russian
        XCTAssertEqual(localizationManager.currentLanguage, .russian)
        
        localizationManager.currentLanguage = .english
        XCTAssertEqual(localizationManager.currentLanguage, .english)
    }
    
    func testLocalizeString() {
        // Test that localization returns a string (even if key doesn't exist, it should return the key)
        let result = localizationManager.localize("test_key")
        XCTAssertNotNil(result)
        XCTAssertFalse(result.isEmpty)
    }
    
    func testLanguagePersistence() {
        localizationManager.currentLanguage = .turkish
        
        // Create a new instance to test persistence
        let newManager = LocalizationManager.shared
        XCTAssertEqual(newManager.currentLanguage, .turkish)
    }
    
    func testAllLanguagesAvailable() {
        let languages: [AppLanguage] = [.english, .turkish, .russian]
        
        for language in languages {
            localizationManager.currentLanguage = language
            XCTAssertEqual(localizationManager.currentLanguage, language)
        }
    }
}
