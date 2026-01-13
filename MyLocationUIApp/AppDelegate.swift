//
//  AppDelegate.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import UIKit
import Firebase

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Firebase is configured in MyLocationUIAppApp.init()
        // This delegate method is here to satisfy Firebase's AppDelegateSwizzler requirements
        return true
    }
}
