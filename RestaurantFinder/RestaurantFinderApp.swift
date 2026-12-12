//
//  RestaurantFinderApp.swift
//  RestaurantFinder
//
//  Created by Hoang Nguyen on 10/9/25.
//

import SwiftUI
import FirebaseCore

@main
struct RestaurantFinderApp: App {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var favoritesManager = FavoritesManager.shared
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(authVM)
                .environmentObject(favoritesManager)
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
    FirebaseApp.configure()

    return true
  }
}
