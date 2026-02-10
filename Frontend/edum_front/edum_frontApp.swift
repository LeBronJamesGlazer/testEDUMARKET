//
//  edum_frontApp.swift
//  edum_front
//
//  Main app entry point
//

import SwiftUI

@main
struct edum_frontApp: App {
    @StateObject private var authManager = AuthManager()
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authManager)
                .environmentObject(AppState.shared)
        }
    }
}
